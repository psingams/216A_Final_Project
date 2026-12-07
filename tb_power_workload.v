`timescale 1ps/1ps
`default_nettype none

// Design selection: compile with exactly one of +define+WORKLOAD_BASE (baseline,
// full_adder_64_unopt.v) or +define+WORKLOAD_OPT (optimized, full_adder_64.v).
// Each design writes its own manifest, VCD and CSV files so runs never overwrite
// each other. With neither define, the macros below are undefined and vlog fails.
`ifdef WORKLOAD_BASE
  `define WL_TAG        "base"
  `define WL_ADDER_RTL  "full_adder_64_unopt.v"
  `define WL_MANIFEST   "power_workload_base.tcl"
  `define WL_VCD        "power_workload_base.vcd"
  `define WL_REQ_CSV    "power_requests_base.csv"
  `define WL_RESP_CSV   "power_responses_base.csv"
`elsif WORKLOAD_OPT
  `define WL_TAG        "opt"
  `define WL_ADDER_RTL  "full_adder_64.v"
  `define WL_MANIFEST   "power_workload_opt.tcl"
  `define WL_VCD        "power_workload_opt.vcd"
  `define WL_REQ_CSV    "power_requests_opt.csv"
  `define WL_RESP_CSV   "power_responses_opt.csv"
`endif

// Power workload, Verilog-2001. Same file and parameters for both designs.
// FU encodings follow the project: ALU=0, ADD=1, REG=2.
module tb_power_workload;
    parameter integer REQUESTS = 300;
    parameter integer MAX_CYCLES = 200000;
    parameter [31:0] OPERAND_SEED = 32'h216A2026;
    localparam integer PERIOD_PS = 600;

    reg clk, reset_n, req_valid;
    wire req_ready, resp_valid;
    reg [1:0] req_unit;
    reg [2:0] req_opcode;
    reg [63:0] req_a, req_b;
    reg [3:0] req_addr;
    reg req_cin, req_write;
    wire [64:0] resp_data;
    wire [1:0] resp_unit;

    Project_Top dut (
        .clk(clk), .reset_n(reset_n),
        .req_valid(req_valid), .req_ready(req_ready),
        .req_unit(req_unit), .req_opcode(req_opcode),
        .req_a(req_a), .req_b(req_b), .req_addr(req_addr),
        .req_cin(req_cin), .req_write(req_write),
        .resp_valid(resp_valid), .resp_data(resp_data), .resp_unit(resp_unit)
    );

    reg [1:0] units [0:REQUESTS-1];
    reg [2:0] opcodes [0:REQUESTS-1];
    reg [63:0] operands_a [0:REQUESTS-1];
    reg [63:0] operands_b [0:REQUESTS-1];
    reg [3:0] addresses [0:REQUESTS-1];
    reg carry_ins [0:REQUESTS-1];
    reg writes [0:REQUESTS-1];
    reg [15:0] reference_reg [0:15];
    reg [31:0] rng, r0, r1, r2, r3, r4;
    reg [3:0] paired_reg_address;
    reg measuring, stalled_last;
    reg [139:0] stalled_fields;
    reg [64:0] expected;
    integer accepted, completed, elapsed_cycles;
    integer accepted_alu, accepted_add, accepted_reg;
    integer completed_alu, completed_add, completed_reg;
    integer i, ordinal, requests_file, responses_file, manifest;
    time start_ps, end_ps;

    initial begin clk = 1'b0; forever #(PERIOD_PS/2) clk = ~clk; end

    // Explicit unsigned 32-bit xorshift, avoiding simulator-specific $random.
    task random_word;
        output [31:0] value;
        begin
            rng = rng ^ (rng << 13);
            rng = rng ^ (rng >> 17);
            rng = rng ^ (rng << 5);
            value = rng;
        end
    endtask

    task fail;
        input [8*160-1:0] reason;
        begin
            $display("POWER_WORKLOAD_FAIL at %0t ps: %0s", $time, reason);
            // Success manifest is written ONLY after all checks pass.
            $finish;
        end
    endtask

    task drive_request;
        input integer index;
        begin
            req_valid  = 1'b1;
            req_unit   = units[index];
            req_opcode = opcodes[index];
            req_a      = operands_a[index];
            req_b      = operands_b[index];
            req_addr   = addresses[index];
            req_cin    = carry_ins[index];
            req_write  = writes[index];
        end
    endtask

    // Sample the protocol at rising edges before the DUT's NBA updates.
    // Requests change only at falling edges. All counters have one writer.
    always @(posedge clk) begin
        if (measuring) begin
            elapsed_cycles = elapsed_cycles + 1;
            if (elapsed_cycles > MAX_CYCLES) fail("Timeout waiting for 300 completed responses");
            if (reset_n !== 1'b1) fail("Reset asserted inside the measurement interval");
            if (stalled_last &&
                ({req_valid, req_unit, req_opcode, req_a, req_b,
                  req_addr, req_cin, req_write} !== stalled_fields))
                fail("Requester changed valid/fields while stalled");
            if ((req_ready !== 1'b0) && (req_ready !== 1'b1))
                fail("Unknown req_ready during workload");
            stalled_last = req_valid && !req_ready;
            stalled_fields = {req_valid, req_unit, req_opcode, req_a, req_b,
                              req_addr, req_cin, req_write};

            if (req_valid && req_ready) begin
                if (accepted >= REQUESTS) fail("Extra request acceptance");
                $fdisplay(requests_file, "%0d,%0d,%0d,%016h,%016h,%01h,%0d,%0d",
                    accepted, req_unit, req_opcode, req_a, req_b,
                    req_addr, req_cin, req_write);
                case (req_unit)
                    0: accepted_alu = accepted_alu + 1;
                    1: accepted_add = accepted_add + 1;
                    2: accepted_reg = accepted_reg + 1;
                    default: fail("Invalid request unit");
                endcase
                accepted = accepted + 1;
            end
            if ((resp_valid !== 1'b0) && (resp_valid !== 1'b1))
                fail("Unknown resp_valid during workload");
            if (resp_valid) begin
                if (completed >= accepted) fail("Unsolicited or duplicate response");
                if (resp_unit !== units[completed]) fail("Response unit/order mismatch");
                if ((^resp_data) === 1'bx) fail("Unknown response data");
                case (units[completed])
                    0: begin
                        // Exact Lab 2 opcode map is not supplied here. Preserve it
                        // in the RTL; compare all ALU response bits across runs.
                        if (resp_data[64:16] !== 49'd0)
                            fail("ALU response is not zero-extended from 16 bits");
                        completed_alu = completed_alu + 1;
                    end
                    1: begin
                        expected = {1'b0, operands_a[completed]} +
                                   {1'b0, operands_b[completed]} + carry_ins[completed];
                        if (resp_data !== expected) fail("Adder response mismatch");
                        completed_add = completed_add + 1;
                    end
                    2: begin
                        expected = 65'd0;
                        if (writes[completed])
                            reference_reg[addresses[completed]] = operands_a[completed][15:0];
                        else
                            expected = {49'd0, reference_reg[addresses[completed]]};
                        if (resp_data !== expected) fail("Register-file response mismatch");
                        completed_reg = completed_reg + 1;
                    end
                endcase
                $fdisplay(responses_file, "%0d,%0d,%017h", completed, resp_unit, resp_data);
                completed = completed + 1;
            end
        end
    end

    initial begin
        // Invalidate any previous run immediately, including failed reruns.
        manifest = $fopen(`WL_MANIFEST, "w");
        if (!manifest) fail("Cannot invalidate previous workload manifest");
        $fdisplay(manifest, "set MEAS_SUCCESS 0");
        $fclose(manifest);
        if (REQUESTS != 300) fail("Use exactly 300 requests for this workload");
        if (OPERAND_SEED == 0) fail("xorshift seed must be nonzero");
        reset_n = 0; req_valid = 0; req_unit = 0; req_opcode = 0;
        req_a = 0; req_b = 0; req_addr = 0; req_cin = 0; req_write = 0;
        measuring = 0; stalled_last = 0; stalled_fields = 0;
        accepted = 0; completed = 0; elapsed_cycles = 0;
        accepted_alu = 0; accepted_add = 0; accepted_reg = 0;
        completed_alu = 0; completed_add = 0; completed_reg = 0;
        rng = OPERAND_SEED; paired_reg_address = 0;
        for (i = 0; i < 16; i = i + 1) reference_reg[i] = 0;
        // Precompute every request before simulation: stalls cannot alter RNG use.
        for (i = 0; i < REQUESTS; i = i + 1) begin
            random_word(r0); random_word(r1); random_word(r2);
            random_word(r3); random_word(r4);
            ordinal = i / 3;
            units[i] = i % 3;
            opcodes[i] = (units[i] == 0) ? (ordinal % 8) : 0;
            operands_a[i] = {r0, r1}; operands_b[i] = {r2, r3};
            addresses[i] = r4[3:0]; carry_ins[i] = r4[4];
            writes[i] = (units[i] == 2) && ((ordinal % 2) == 0);
            if (units[i] == 2) begin
                if (writes[i]) paired_reg_address = r4[3:0];
                addresses[i] = paired_reg_address;
            end
        end
        requests_file = $fopen(`WL_REQ_CSV, "w");
        responses_file = $fopen(`WL_RESP_CSV, "w");
        if (!requests_file || !responses_file) fail("Cannot open workload traces");
        $fdisplay(requests_file, "index,unit,opcode,a,b,addr,cin,write");
        $fdisplay(responses_file, "index,unit,data");
        repeat (5) begin
            @(posedge clk);
            #1;
            if ((req_ready !== 1'b0) || (resp_valid !== 1'b0))
                fail("req_ready and resp_valid must be zero during reset");
        end
        @(negedge clk);
        // Start at a falling edge after reset initialization, before request 0.
        // Finish at the falling edge after observing response 299.
        reset_n = 1;
        start_ps = $time;
        measuring = 1;
        $dumpfile(`WL_VCD);
        $dumpvars(0, tb_power_workload.dut);
        drive_request(0);
        while (accepted < REQUESTS) begin
            @(negedge clk);
            if (accepted < REQUESTS) drive_request(accepted);
            else req_valid = 0;
        end
        if (completed < REQUESTS) begin
            wait (completed == REQUESTS);
            @(negedge clk);
        end
        end_ps = $time;
        measuring = 0;
        if ((end_ps - start_ps) != elapsed_cycles * PERIOD_PS)
            fail("Duration does not equal elapsed_cycles times 600 ps");
        if ((accepted_alu != 100) || (accepted_add != 100) || (accepted_reg != 100) ||
            (completed_alu != 100) || (completed_add != 100) || (completed_reg != 100))
            fail("Expected exactly 100 accepted/completed requests per FU");
        $dumpflush;
        $fclose(requests_file); $fclose(responses_file);
        manifest = $fopen(`WL_MANIFEST, "w");
        if (!manifest) fail("Cannot open successful workload manifest");
        $fdisplay(manifest, "# Generated only after successful workload completion.");
        $fdisplay(manifest, "set MEAS_SCHEMA 1");
        $fdisplay(manifest, "set MEAS_SUCCESS 1");
        $fdisplay(manifest, "set MEAS_PERIOD_PS %0d", PERIOD_PS);
        $fdisplay(manifest, "set MEAS_START_PS %0d", start_ps);
        $fdisplay(manifest, "set MEAS_END_PS %0d", end_ps);
        $fdisplay(manifest, "set MEAS_CYCLES %0d", elapsed_cycles);
        $fdisplay(manifest, "set MEAS_ACCEPTED %0d", accepted);
        $fdisplay(manifest, "set MEAS_COMPLETED %0d", completed);
        $fdisplay(manifest, "set MEAS_ALU_COMPLETED %0d", completed_alu);
        $fdisplay(manifest, "set MEAS_ADD_COMPLETED %0d", completed_add);
        $fdisplay(manifest, "set MEAS_REG_COMPLETED %0d", completed_reg);
        $fdisplay(manifest, "set MEAS_SEED_HEX %08h", OPERAND_SEED);
        $fdisplay(manifest, "set MEAS_POLICY saturated_hold_until_accept_v1");
        $fdisplay(manifest, "set MEAS_ACTIVITY_KIND RTL_VCD");
        $fdisplay(manifest, "set MEAS_VCD_SCOPE tb_power_workload/dut");
        $fdisplay(manifest, "set MEAS_VCD_FILE %0s", `WL_VCD);
        $fdisplay(manifest, "set MEAS_DESIGN_TAG %0s", `WL_TAG);
        $fdisplay(manifest, "set MEAS_ADDER_RTL %0s", `WL_ADDER_RTL);
        $fclose(manifest);
        $display("POWER_WORKLOAD_PASS design=%0s completed=%0d cycles=%0d interval=[%0d,%0d] ps seed=%08h",
            `WL_TAG, completed, elapsed_cycles, start_ps, end_ps, OPERAND_SEED);
        $finish;
    end
endmodule
`default_nettype wire
