`timescale 1ns/1ps

module tb_dispatcher_resp;

    // 600 ps clock period (half-period = 0.3 ns)
    localparam real CLK_PERIOD = 0.6;

    reg          clk;
    reg          reset_n;

    // Mock FIFO signals
    reg          fifo_empty;
    reg  [138:0] fifo_head;
    wire         fifo_pop;

    // Power controller signals
    wire [2:0]   wake_req;
    wire [2:0]   sleep_req;
    reg  [2:0]   fu_active;

    // FU handshake & operand signals
    wire [2:0]   fu_start;
    reg  [2:0]   fu_done;

    wire [63:0]  add_a, add_b;
    wire         add_cin;
    wire [7:0]   alu_a, alu_b;
    wire [2:0]   alu_opcode;
    wire         reg_write;
    wire [3:0]   reg_addr;
    wire [15:0]  reg_wdata;

    // FU result inputs to response_selector
    reg  [63:0]  add_sum;
    reg          add_cout;
    reg  [15:0]  alu_result;
    reg  [15:0]  reg_rdata;

    // Top-level response outputs
    wire         resp_valid;
    wire [64:0]  resp_data;
    wire [1:0]   resp_unit;

    // Internal glue wire between dispatcher and response_selector
    wire         resp_capture;

    // Test tracking
    integer errors;
    integer pop_count;
    integer wake_cycles;

    // -------------------------------------------------------------------------
    // DUT Instantiations
    // -------------------------------------------------------------------------
    dispatcher u_disp (
        .clk          (clk),
        .reset_n      (reset_n),
        .fifo_empty   (fifo_empty),
        .fifo_head    (fifo_head),
        .fifo_pop     (fifo_pop),
        .wake_req     (wake_req),
        .sleep_req    (sleep_req),
        .fu_active    (fu_active),
        .fu_start     (fu_start),
        .fu_done      (fu_done),
        .add_a        (add_a),
        .add_b        (add_b),
        .add_cin      (add_cin),
        .alu_a        (alu_a),
        .alu_b        (alu_b),
        .alu_opcode   (alu_opcode),
        .reg_write    (reg_write),
        .reg_addr     (reg_addr),
        .reg_wdata    (reg_wdata),
        .resp_unit    (resp_unit),
        .resp_capture (resp_capture),
        .resp_valid   (resp_valid)
    );

    response_selector u_resp (
        .clk           (clk),
        .reset_n       (reset_n),
        .sel_unit      (resp_unit),
        .reg_was_write (reg_write),
        .resp_capture  (resp_capture),
        .add_sum       (add_sum),
        .add_cout      (add_cout),
        .alu_result    (alu_result),
        .reg_rdata     (reg_rdata),
        .resp_data     (resp_data)
    );

    // -------------------------------------------------------------------------
    // Clock Generation
    // -------------------------------------------------------------------------
    initial clk = 1'b0;
    always #(CLK_PERIOD / 2.0) clk = ~clk;

    // -------------------------------------------------------------------------
    // Helper Task: Run One Full Transaction & Self-Check
    // -------------------------------------------------------------------------
    task run_and_check_tx;
        input [1:0]  t_unit;
        input [2:0]  t_opcode;
        input [63:0] t_a;
        input [63:0] t_b;
        input [3:0]  t_addr;
        input        t_cin;
        input        t_write;
        input [1:0]  exec_latency;
        input [64:0] exp_data;
        reg   [2:0]  exp_onehot;
        integer      i;
        begin
            case (t_unit)
                2'b00:   exp_onehot = 3'b001; // ALU
                2'b01:   exp_onehot = 3'b010; // ADD
                2'b10:   exp_onehot = 3'b100; // REG
                default: exp_onehot = 3'b000;
            endcase

            // Present request at FIFO head
            @(negedge clk);
            fifo_head  = {t_unit, t_opcode, t_a, t_b, t_addr, t_cin, t_write};
            fifo_empty = 1'b0;

            // Check S_IDLE -> S_WAKE outputs before rising edge
            #0.05;
            if (fifo_pop !== 1'b1) begin
                $display("[FAIL] Time %0t: fifo_pop not asserted in S_IDLE", $time);
                errors = errors + 1;
            end
            if (wake_req !== exp_onehot) begin
                $display("[FAIL] Time %0t: wake_req=%b, expected %b", $time, wake_req, exp_onehot);
                errors = errors + 1;
            end

            // Advance clock: request pops and latches
            @(posedge clk);
            @(negedge clk);
            fifo_empty = 1'b1; // Simulate single-entry drain

            // Verify operand routing to target FU
            case (t_unit)
                2'b00: begin
                    if (alu_a !== t_a[7:0] || alu_b !== t_b[7:0] || alu_opcode !== t_opcode) begin
                        $display("[FAIL] Time %0t: ALU operand mismatch", $time);
                        errors = errors + 1;
                    end
                end
                2'b01: begin
                    if (add_a !== t_a || add_b !== t_b || add_cin !== t_cin) begin
                        $display("[FAIL] Time %0t: Adder operand mismatch", $time);
                        errors = errors + 1;
                    end
                end
                2'b10: begin
                    if (reg_addr !== t_addr || reg_write !== t_write || reg_wdata !== t_a[15:0]) begin
                        $display("[FAIL] Time %0t: REG operand mismatch", $time);
                        errors = errors + 1;
                    end
                end
            endcase

            // Simulate 10-cycle wake-up latency
            for (i = 0; i < 9; i = i + 1) begin
                @(posedge clk);
                #0.05;
                if (fu_start !== 3'b000) begin
                    $display("[FAIL] Time %0t: fu_start asserted prematurely during WAKE", $time);
                    errors = errors + 1;
                end
            end

            // On 10th cycle, assert fu_active
            @(negedge clk);
            fu_active = exp_onehot;
            #0.05;
            if (fu_start !== exp_onehot) begin
                $display("[FAIL] Time %0t: fu_start=%b, expected %b when active", $time, fu_start, exp_onehot);
                errors = errors + 1;
            end

            // Move into S_EXECUTE
            @(posedge clk);
            @(negedge clk);
            if (fu_start !== 3'b000) begin
                $display("[FAIL] Time %0t: fu_start held high for >1 cycle", $time);
                errors = errors + 1;
            end

            // Wait execution latency cycles
            repeat (exec_latency) @(posedge clk);

            // Assert fu_done for 1 cycle
            @(negedge clk);
            fu_done = exp_onehot;
            #0.05;
            if (sleep_req !== exp_onehot) begin
                $display("[FAIL] Time %0t: sleep_req=%b, expected %b on done", $time, sleep_req, exp_onehot);
                errors = errors + 1;
            end

            // Transition to S_RESPOND (power controller drops active on sleep_req)
            @(posedge clk);
            @(negedge clk);
            fu_done   = 3'b000;
            fu_active = 3'b000;
            #0.05;

            // Check external response interface
            if (resp_valid !== 1'b1) begin
                $display("[FAIL] Time %0t: resp_valid not asserted in S_RESPOND", $time);
                errors = errors + 1;
            end
            if (resp_unit !== t_unit) begin
                $display("[FAIL] Time %0t: resp_unit=%b, expected %b", $time, resp_unit, t_unit);
                errors = errors + 1;
            end
            if (resp_data !== exp_data) begin
                $display("[FAIL] Time %0t: resp_data=%h, expected %h", $time, resp_data, exp_data);
                errors = errors + 1;
            end

            // Return to S_IDLE
            @(posedge clk);
            @(negedge clk);
            #0.05;
            if (resp_valid !== 1'b0) begin
                $display("[FAIL] Time %0t: resp_valid held high for >1 cycle", $time);
                errors = errors + 1;
            end
        end
    endtask

    // -------------------------------------------------------------------------
    // Main Stimulus Sequence
    // -------------------------------------------------------------------------
    initial begin
        // Initialize signals
        errors     = 0;
        reset_n    = 1'b0;
        fifo_empty = 1'b1;
        fifo_head  = 139'd0;
        fu_active  = 3'b000;
        fu_done    = 3'b000;
        add_sum    = 64'd0;
        add_cout   = 1'b0;
        alu_result = 16'd0;
        reg_rdata  = 16'd0;

        // Release reset after 2 cycles
        repeat (2) @(posedge clk);
        @(negedge clk);
        reset_n = 1'b1;

        // 1. Test ALU Operation (unit=00, 16-bit result zero-extended to 65 bits)
        alu_result = 16'hFE01;
        run_and_check_tx(
            2'b00, 3'b010, 64'd255, 64'd255, 4'd0, 1'b0, 1'b0,
            2'd1, {49'd0, 16'hFE01}
        );

        // 2. Test 64-bit Adder Operation (unit=01, {Cout, Sum[63:0]})
        add_sum  = 64'h0000_0000_0000_0000;
        add_cout = 1'b1;
        run_and_check_tx(
            2'b01, 3'b000, 64'hFFFF_FFFF_FFFF_FFFF, 64'd0, 4'd0, 1'b1, 1'b0,
            2'd2, {1'b1, 64'h0000_0000_0000_0000}
        );

        // 3. Test REG Write (unit=10, write=1 -> resp_data must be 0 even if rdata != 0)
        reg_rdata = 16'hDEAD;
        run_and_check_tx(
            2'b10, 3'b000, 64'h0000_0000_0000_BEEF, 64'd0, 4'hA, 1'b0, 1'b1,
            2'd1, 65'd0
        );

        // 4. Test REG Read (unit=10, write=0 -> 16-bit rdata zero-extended to 65 bits)
        reg_rdata = 16'hBEEF;
        run_and_check_tx(
            2'b10, 3'b000, 64'd0, 64'd0, 4'hA, 1'b0, 1'b0,
            2'd1, {49'd0, 16'hBEEF}
        );

        // 5. Test Asynchronous Reset During WAKE State
        @(negedge clk);
        fifo_head  = {2'b01, 3'b000, 64'd12, 64'd34, 4'd0, 1'b0, 1'b0};
        fifo_empty = 1'b0;
        @(posedge clk);
        @(negedge clk);
        fifo_empty = 1'b1;

        // Assert reset mid-wake
        reset_n = 1'b0;
        #0.1;
        if (resp_valid !== 1'b0 || fu_start !== 3'b000 || wake_req !== 3'b000) begin
            $display("[FAIL] Time %0t: Outputs not cleared on async reset", $time);
            errors = errors + 1;
        end
        @(posedge clk);
        @(negedge clk);
        reset_n = 1'b1;

        // Summary
        repeat (3) @(posedge clk);
        if (errors == 0)
            $display("\n[PASS] All dispatcher & response_selector checks passed!");
        else
            $display("\n[FAIL] Completed with %0d error(s).", errors);

        $finish;
    end

endmodule