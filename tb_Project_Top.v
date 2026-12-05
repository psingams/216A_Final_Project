`timescale 1ps/1ps
`default_nettype none

////////////////////////////////////////////////////////////////////////////////
// Module: tb_Project_Top
// Description:
//   Self-checking system-level Verilog-2001 testbench for Project_Top
//   following UCLA ECEM216A Fall 2026 Project Specification & Lab 2 ALU spec.
//
//   Works with both baseline and optimized Project_Top implementations
//   (independent of internal hierarchy or FU execution latencies).
//
//   Optional plusargs:
//     +VCD         : Dump VCD ("project_top_power.vcd") over Test 9 (the
//                    300-request power workload, excluding reset).
//     +POWER_ONLY  : Skip functional tests 1-8 and run only reset + Test 9
//                    (reproducible 300-request power-evaluation workload).
//
//   Optional compile-time macro:
//     +define+CHECK_INTERNAL_WAKE : If Project_Top exposes hierarchical
//       signals `WAKE_CTRL_PATH.fu_waking` / `fu_active`, verify exact
//       10-cycle WAKING duration internally in addition to top-level checks.
////////////////////////////////////////////////////////////////////////////////

module tb_Project_Top;

    // -------------------------------------------------------------------------
    // Parameters & Encodings (Mandatory Project_Top Spec)
    // -------------------------------------------------------------------------
    localparam integer CLK_PERIOD_PS  = 600;
    localparam integer HALF_PERIOD_PS = 300;
    localparam integer WAKE_CYCLES    = 10;
    localparam integer FIFO_DEPTH     = 3;
    localparam integer MAX_INFLIGHT   = FIFO_DEPTH + 1; // 3 in FIFO + 1 in service

    // Unit encodings
    localparam [1:0] UNIT_ALU = 2'b00;
    localparam [1:0] UNIT_ADD = 2'b01;
    localparam [1:0] UNIT_REG = 2'b10;

    // Lab 2 ALU opcodes
    localparam [2:0] ALU_ADD  = 3'b000; // A + B (unsigned)
    localparam [2:0] ALU_SUB  = 3'b001; // A - B (16-bit signed 2's complement)
    localparam [2:0] ALU_MUL  = 3'b010; // A * B (unsigned)
    localparam [2:0] ALU_AND  = 3'b011; // A & B
    localparam [2:0] ALU_XOR  = 3'b100; // A ^ B
    localparam [2:0] ALU_UN5  = 3'b101; // Unused -> 0
    localparam [2:0] ALU_SUB4 = 3'b110; // 4 * (A - B) (16-bit signed 2's comp)
    localparam [2:0] ALU_UN7  = 3'b111; // Unused -> 0

    // Scoreboard / watchdog limits
    localparam integer SB_DEPTH            = 32;
    localparam integer DEADLOCK_CYCLE_LIM  = 200;
    localparam integer MIN_ACCEPT_TO_RESP  = 12; // >= 1 FIFO + 10 WAKE + >=1 EXEC
    localparam integer MIN_INTER_RESP_GAP  = 11; // >= 10 WAKE + >=1 EXEC

    // -------------------------------------------------------------------------
    // DUT I/O Signals
    // -------------------------------------------------------------------------
    reg         clk;
    reg         reset_n;
    reg         req_valid;
    wire        req_ready;
    reg  [1:0]  req_unit;
    reg  [2:0]  req_opcode;
    reg  [63:0] req_a;
    reg  [63:0] req_b;
    reg  [3:0]  req_addr;
    reg         req_cin;
    reg         req_write;

    wire        resp_valid;
    wire [64:0] resp_data;
    wire [1:0]  resp_unit;

    // ModelSim batch-check flag (remains 0 until all checks succeed)
    reg         test_passed;

    // -------------------------------------------------------------------------
    // DUT Instantiation (Mandatory Top-Level Port List)
    // -------------------------------------------------------------------------
    Project_Top dut (
        .clk        (clk),
        .reset_n    (reset_n),
        .req_valid  (req_valid),
        .req_ready  (req_ready),
        .req_unit   (req_unit),
        .req_opcode (req_opcode),
        .req_a      (req_a),
        .req_b      (req_b),
        .req_addr   (req_addr),
        .req_cin    (req_cin),
        .req_write  (req_write),
        .resp_valid (resp_valid),
        .resp_data  (resp_data),
        .resp_unit  (resp_unit)
    );

    // -------------------------------------------------------------------------
    // 600 ps Clock Generation
    // -------------------------------------------------------------------------
    initial clk = 1'b0;
    always #HALF_PERIOD_PS clk = ~clk;

    // -------------------------------------------------------------------------
    // Scoreboard & Shadow State
    // -------------------------------------------------------------------------
    reg  [15:0] shadow_reg [0:15];

    reg  [1:0]  sb_unit       [0:SB_DEPTH-1];
    reg  [64:0] sb_data       [0:SB_DEPTH-1];
    integer     sb_accept_cyc [0:SB_DEPTH-1];
    integer     sb_id         [0:SB_DEPTH-1];
    integer     sb_head;
    integer     sb_tail;
    integer     sb_count;

    integer     sim_cycle;
    integer     next_req_id;
    integer     prev_resp_cycle;
    reg         prev_resp_valid;
    reg         last_req_accepted;

    // Stability checker for requester inputs under backpressure
    reg         prev_reset_n;
    reg         prev_req_valid;
    reg         prev_req_ready;
    reg  [1:0]  prev_req_unit;
    reg  [2:0]  prev_req_opcode;
    reg  [63:0] prev_req_a;
    reg  [63:0] prev_req_b;
    reg  [3:0]  prev_req_addr;
    reg         prev_req_cin;
    reg         prev_req_write;

    // Coverage & statistics counters
    integer     errors;
    integer     total_accepted;
    integer     total_responses;
    integer     total_canceled;
    integer     unit_cnt [0:2];
    integer     alu_op_cnt [0:7];
    integer     reg_wr_cnt;
    integer     reg_rd_cnt;
    integer     backpressure_cycles;
    integer     b2b_accept_cnt;
    integer     max_inflight_seen;
    integer     reset_active_cnt;

    // Latency tracking (per FU)
    integer     iso_lat_min [0:2];
    integer     last_resp_gap;
    integer     last_resp_latency;

    // Power workload timing capture
    time        pwr_start_time;
    time        pwr_end_time;
    integer     pwr_start_cycle;
    integer     pwr_end_cycle;
    reg         vcd_enabled;
    reg         power_only;

    // Loop & temporary variables
    integer     idx;
    reg  [31:0] prng_state;

    // -------------------------------------------------------------------------
    // Deterministic 32-bit PRNG (LCG) & Golden Reference Functions
    // -------------------------------------------------------------------------
    function [31:0] next_lcg;
        input [31:0] state;
        begin
            next_lcg = state * 32'd1664525 + 32'd1013904223;
        end
    endfunction

    function [15:0] expected_alu;
        input [2:0] op;
        input [7:0] a;
        input [7:0] b;
        reg   [15:0] a16;
        reg   [15:0] b16;
        reg   [15:0] diff16;
        begin
            a16    = {8'd0, a};
            b16    = {8'd0, b};
            diff16 = a16 - b16;
            case (op)
                ALU_ADD:  expected_alu = a16 + b16;
                ALU_SUB:  expected_alu = diff16;
                ALU_MUL:  expected_alu = a16 * b16;
                ALU_AND:  expected_alu = a16 & b16;
                ALU_XOR:  expected_alu = a16 ^ b16;
                ALU_UN5:  expected_alu = 16'h0000;
                ALU_SUB4: expected_alu = {diff16[13:0], 2'b00};
                ALU_UN7:  expected_alu = 16'h0000;
                default:  expected_alu = 16'h0000;
            endcase
        end
    endfunction

    function [64:0] expected_adder;
        input [63:0] a;
        input [63:0] b;
        input        cin;
        begin
            expected_adder = {1'b0, a} + {1'b0, b} + {64'd0, cin};
        end
    endfunction

    // -------------------------------------------------------------------------
    // Monotonic Simulation Cycle Counter
    // -------------------------------------------------------------------------
    initial sim_cycle = 0;
    always @(posedge clk) begin
        sim_cycle <= sim_cycle + 1;
    end

    // -------------------------------------------------------------------------
    // Continuous Self-Checking Scoreboard & Protocol Monitor
    // -------------------------------------------------------------------------
    always @(posedge clk or negedge reset_n) begin : sb_monitor
        reg         do_resp;
        reg         do_acc;
        integer     post_inflight;
        integer     lat;
        integer     gap;
        integer     r;
        reg  [64:0] exp_val;

        if (!reset_n) begin
            if ((^sb_count !== 1'bx) && (sb_count > 0)) begin
                reset_active_cnt <= reset_active_cnt + 1;
                total_canceled   <= total_canceled + sb_count;
            end
            for (r = 0; r < 16; r = r + 1) begin
                shadow_reg[r] <= 16'h0000;
            end
            sb_head           <= 0;
            sb_tail           <= 0;
            sb_count          <= 0;
            prev_resp_cycle   <= -1;
            prev_resp_valid   <= 1'b0;
            last_req_accepted <= 1'b0;
            prev_reset_n      <= 1'b0;
            prev_req_valid    <= 1'b0;
            prev_req_ready    <= 1'b0;
        end else begin
            // Check for X/Z on mandatory handshake controls
            if (req_ready !== 1'b0 && req_ready !== 1'b1) begin
                $display("[FAIL] t=%0t ps (cyc %0d): req_ready is X/Z (%b)",
                         $time, sim_cycle, req_ready);
                errors = errors + 1;
            end
            if (resp_valid !== 1'b0 && resp_valid !== 1'b1) begin
                $display("[FAIL] t=%0t ps (cyc %0d): resp_valid is X/Z (%b)",
                         $time, sim_cycle, resp_valid);
                errors = errors + 1;
            end

            // Verify TB requester stability rule under backpressure
            if (prev_reset_n && prev_req_valid && !prev_req_ready) begin
                if (req_valid !== 1'b1 ||
                    req_unit   !== prev_req_unit   ||
                    req_opcode !== prev_req_opcode ||
                    req_a      !== prev_req_a      ||
                    req_b      !== prev_req_b      ||
                    req_addr   !== prev_req_addr   ||
                    req_cin    !== prev_req_cin    ||
                    req_write  !== prev_req_write) begin
                    $display("[FAIL] t=%0t ps (cyc %0d): Request fields changed while req_ready=0!",
                             $time, sim_cycle);
                    errors = errors + 1;
                end
            end

            do_resp = (resp_valid === 1'b1);
            do_acc  = (req_valid === 1'b1 && req_ready === 1'b1);

            // 1. Check Response Interface
            if (do_resp) begin
                if (prev_resp_valid) begin
                    $display("[FAIL] t=%0t ps (cyc %0d): resp_valid asserted for >1 consecutive cycle!",
                             $time, sim_cycle);
                    errors = errors + 1;
                end

                if (sb_count == 0) begin
                    $display("[FAIL] t=%0t ps (cyc %0d): Spurious/duplicated response! resp_unit=%b resp_data=%h",
                             $time, sim_cycle, resp_unit, resp_data);
                    errors = errors + 1;
                end else begin
                    if (resp_unit !== sb_unit[sb_head]) begin
                        $display("[FAIL] t=%0t ps (cyc %0d): Out-of-order/wrong unit for req #%0d! Got unit=%b, expected %b",
                                 $time, sim_cycle, sb_id[sb_head], resp_unit, sb_unit[sb_head]);
                        errors = errors + 1;
                    end

                    if ((^resp_data) === 1'bx) begin
                        $display("[FAIL] t=%0t ps (cyc %0d): X/Z detected in resp_data=%h for req #%0d",
                                 $time, sim_cycle, resp_data, sb_id[sb_head]);
                        errors = errors + 1;
                    end else if (resp_data !== sb_data[sb_head]) begin
                        $display("[FAIL] t=%0t ps (cyc %0d): Data mismatch for req #%0d (unit=%b)! Got %h, expected %h",
                                 $time, sim_cycle, sb_id[sb_head], sb_unit[sb_head], resp_data, sb_data[sb_head]);
                        errors = errors + 1;
                    end

                    lat = sim_cycle - sb_accept_cyc[sb_head];
                    last_resp_latency <= lat;
                    if (lat < MIN_ACCEPT_TO_RESP) begin
                        $display("[FAIL] t=%0t ps (cyc %0d): Req #%0d completed in %0d cycles (< %0d minimum: FIFO/wake bypassed!)",
                                 $time, sim_cycle, sb_id[sb_head], lat, MIN_ACCEPT_TO_RESP);
                        errors = errors + 1;
                    end

                    if (prev_resp_cycle >= 0) begin
                        gap = sim_cycle - prev_resp_cycle;
                        last_resp_gap <= gap;
                        if (gap < MIN_INTER_RESP_GAP) begin
                            $display("[FAIL] t=%0t ps (cyc %0d): Inter-response gap %0d cycles (< %0d minimum: wake-up skipped!)",
                                     $time, sim_cycle, gap, MIN_INTER_RESP_GAP);
                            errors = errors + 1;
                        end
                    end

                    sb_head <= (sb_head == SB_DEPTH - 1) ? 0 : (sb_head + 1);
                end

                prev_resp_cycle <= sim_cycle;
                total_responses <= total_responses + 1;
            end
            prev_resp_valid <= do_resp;

            // 2. Track Request Acceptance & Compute Golden Expectation in FIFO Order
            if (do_acc) begin
                if (req_unit == 2'b11) begin
                    $display("[FAIL] t=%0t ps (cyc %0d): Reserved req_unit=2'b11 driven!",
                             $time, sim_cycle);
                    errors = errors + 1;
                end

                case (req_unit)
                    UNIT_ALU: begin
                        exp_val = {49'd0, expected_alu(req_opcode, req_a[7:0], req_b[7:0])};
                        unit_cnt[0] <= unit_cnt[0] + 1;
                        if ((^req_opcode) !== 1'bx) begin
                            alu_op_cnt[req_opcode] <= alu_op_cnt[req_opcode] + 1;
                        end
                    end
                    UNIT_ADD: begin
                        exp_val = expected_adder(req_a, req_b, req_cin);
                        unit_cnt[1] <= unit_cnt[1] + 1;
                    end
                    UNIT_REG: begin
                        unit_cnt[2] <= unit_cnt[2] + 1;
                        if (req_write) begin
                            exp_val = 65'd0;
                            shadow_reg[req_addr] <= req_a[15:0];
                            reg_wr_cnt <= reg_wr_cnt + 1;
                        end else begin
                            exp_val = {49'd0, shadow_reg[req_addr]};
                            reg_rd_cnt <= reg_rd_cnt + 1;
                        end
                    end
                    default: exp_val = 65'd0;
                endcase

                if (sb_count >= SB_DEPTH) begin
                    $display("[FAIL] t=%0t ps (cyc %0d): Scoreboard overflow!", $time, sim_cycle);
                    errors = errors + 1;
                end else begin
                    sb_unit[sb_tail]       <= req_unit;
                    sb_data[sb_tail]       <= exp_val;
                    sb_accept_cyc[sb_tail] <= sim_cycle;
                    sb_id[sb_tail]         <= next_req_id;
                    sb_tail                <= (sb_tail == SB_DEPTH - 1) ? 0 : (sb_tail + 1);
                end

                if (prev_req_valid && prev_req_ready) begin
                    b2b_accept_cnt <= b2b_accept_cnt + 1;
                end

                next_req_id       <= next_req_id + 1;
                total_accepted    <= total_accepted + 1;
                last_req_accepted <= 1'b1;
            end else begin
                last_req_accepted <= 1'b0;
                if (req_valid === 1'b1 && req_ready === 1'b0) begin
                    backpressure_cycles <= backpressure_cycles + 1;
                end
            end

            // Update outstanding count & enforce <= 4 (1 in service + 3 in FIFO)
            post_inflight = sb_count - (do_resp ? 1 : 0) + (do_acc ? 1 : 0);
            sb_count <= post_inflight;
            if (post_inflight > max_inflight_seen) begin
                max_inflight_seen <= post_inflight;
            end
            if (post_inflight > MAX_INFLIGHT) begin
                $display("[FAIL] t=%0t ps (cyc %0d): Outstanding requests=%0d exceeded capacity %0d (FIFO overflow / missing backpressure!)",
                         $time, sim_cycle, post_inflight, MAX_INFLIGHT);
                errors = errors + 1;
            end

            // Latch requester inputs for next-cycle backpressure stability check
            prev_reset_n    <= 1'b1;
            prev_req_valid  <= req_valid;
            prev_req_ready  <= req_ready;
            prev_req_unit   <= req_unit;
            prev_req_opcode <= req_opcode;
            prev_req_a      <= req_a;
            prev_req_b      <= req_b;
            prev_req_addr   <= req_addr;
            prev_req_cin    <= req_cin;
            prev_req_write  <= req_write;
        end
    end

    // -------------------------------------------------------------------------
    // Optional Internal 10-Cycle Wake-Up Assertion (Define WAKE_CTRL_PATH)
    // -------------------------------------------------------------------------
`ifdef CHECK_INTERNAL_WAKE
    `ifndef WAKE_CTRL_PATH
        `define WAKE_CTRL_PATH tb_Project_Top.dut.u_power_ctrl
    `endif
    integer internal_wake_cnt;
    reg [2:0] internal_wake_unit;
    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            internal_wake_cnt  <= 0;
            internal_wake_unit <= 3'b000;
        end else begin
            if (|(`WAKE_CTRL_PATH.fu_waking)) begin
                if (internal_wake_cnt == 0) begin
                    internal_wake_unit <= `WAKE_CTRL_PATH.fu_waking;
                end else if (`WAKE_CTRL_PATH.fu_waking !== internal_wake_unit) begin
                    $display("[FAIL] t=%0t ps: fu_waking changed FU mid-wake!", $time);
                    errors = errors + 1;
                end
                internal_wake_cnt <= internal_wake_cnt + 1;
            end else begin
                if (internal_wake_cnt != 0 && internal_wake_cnt != WAKE_CYCLES) begin
                    // Note: sleep cancellation can end wake early only on reset
                    $display("[FAIL] t=%0t ps: WAKING lasted %0d cycles (expected %0d)",
                             $time, internal_wake_cnt, WAKE_CYCLES);
                    errors = errors + 1;
                end
                internal_wake_cnt  <= 0;
                internal_wake_unit <= 3'b000;
            end
        end
    end
`endif

    // -------------------------------------------------------------------------
    // Helper Tasks (All Synchronous Tasks Exit at posedge clk + 5 ps)
    // -------------------------------------------------------------------------
    task fail_now;
        input [1023:0] msg;
        begin
            test_passed = 1'b0;
            $display("[FAIL] t=%0t ps (cyc %0d): %0s", $time, sim_cycle, msg);
            $finish;
        end
    endtask

    task stop_req;
        begin
            req_valid  = 1'b0;
            req_unit   = 2'b00;
            req_opcode = 3'b000;
            req_a      = 64'd0;
            req_b      = 64'd0;
            req_addr   = 4'd0;
            req_cin    = 1'b0;
            req_write  = 1'b0;
        end
    endtask

    task idle_cycles;
        input integer n;
        begin
            repeat (n) @(posedge clk);
            #5;
        end
    endtask

    // Drive a request starting at posedge + 5ps; hold stable until accepted.
    // Returns at posedge + 5ps of the accepting clock edge with req_valid still
    // driven so the caller may immediately chain another send_req back-to-back,
    // or call stop_req() to end the burst.
    task send_req;
        input [1:0]  u;
        input [2:0]  op;
        input [63:0] a;
        input [63:0] b;
        input [3:0]  addr;
        input        cin;
        input        wr;
        integer      wait_cyc;
        begin
            req_valid  = 1'b1;
            req_unit   = u;
            req_opcode = op;
            req_a      = a;
            req_b      = b;
            req_addr   = addr;
            req_cin    = cin;
            req_write  = wr;

            wait_cyc = 0;
            @(posedge clk);
            #5;
            while (!last_req_accepted) begin
                wait_cyc = wait_cyc + 1;
                if (wait_cyc > DEADLOCK_CYCLE_LIM) begin
                    fail_now("Deadlock: req_ready stayed 0 for > DEADLOCK_CYCLE_LIM cycles");
                end
                @(posedge clk);
                #5;
            end
        end
    endtask

    task wait_all_drained;
        integer stall_cyc;
        integer prev_resp;
        begin
            stall_cyc = 0;
            while (sb_count > 0) begin
                prev_resp = total_responses;
                @(posedge clk);
                #5;
                if (total_responses == prev_resp)
                    stall_cyc = stall_cyc + 1;
                else
                    stall_cyc = 0;

                if (stall_cyc > DEADLOCK_CYCLE_LIM) begin
                    $display("[FAIL] t=%0t ps: Deadlock! sb_count=%0d stalled for >%0d cycles (oldest req #%0d unit=%b accept_cyc=%0d)",
                             $time, sb_count, DEADLOCK_CYCLE_LIM,
                             sb_id[sb_head], sb_unit[sb_head], sb_accept_cyc[sb_head]);
                    errors = errors + 1;
                    test_passed = 1'b0;
                    $finish;
                end
            end
            // Confirm no spurious trailing resp_valid
            repeat (2) @(posedge clk);
            #5;
        end
    endtask

    task send_single_and_wait;
        input [1:0]  u;
        input [2:0]  op;
        input [63:0] a;
        input [63:0] b;
        input [3:0]  addr;
        input        cin;
        input        wr;
        begin
            send_req(u, op, a, b, addr, cin, wr);
            stop_req();
            wait_all_drained();
        end
    endtask

    task apply_async_reset;
        input integer hold_edges;
        input         drive_req_in_reset;
        input         immediate_assert;
        begin
            if (!immediate_assert) begin
                @(negedge clk);
                #75;
            end else begin
                #10;
            end

            reset_n = 1'b0;
            if (drive_req_in_reset) begin
                req_valid  = 1'b1;
                req_unit   = UNIT_ADD;
                req_opcode = 3'b000;
                req_a      = 64'hCAFE_BABE_DEAD_BEEF;
                req_b      = 64'h1111_2222_3333_4444;
                req_addr   = 4'h5;
                req_cin    = 1'b1;
                req_write  = 1'b1;
            end else begin
                stop_req();
            end

            #5;
            // Asynchronous output check BEFORE any rising clock edge
            if (req_ready !== 1'b0) begin
                $display("[FAIL] t=%0t ps: req_ready=%b during async reset (expected 0 before clock edge)",
                         $time, req_ready);
                errors = errors + 1;
            end
            if (resp_valid !== 1'b0) begin
                $display("[FAIL] t=%0t ps: resp_valid=%b during async reset (expected 0 before clock edge)",
                         $time, resp_valid);
                errors = errors + 1;
            end

            repeat (hold_edges) begin
                @(posedge clk);
                #5;
                if (req_ready !== 1'b0 || resp_valid !== 1'b0) begin
                    $display("[FAIL] t=%0t ps: req_ready=%b resp_valid=%b must remain 0 during reset",
                             $time, req_ready, resp_valid);
                    errors = errors + 1;
                end
            end

            // Release reset asynchronously mid-cycle
            @(negedge clk);
            #75;
            stop_req();
            reset_n = 1'b1;
            #5;

            // Re-align to posedge + 5ps
            @(posedge clk);
            #5;
            if (req_ready !== 1'b1) begin
                $display("[FAIL] t=%0t ps: req_ready=%b after reset release (expected 1 when empty)",
                         $time, req_ready);
                errors = errors + 1;
            end
        end
    endtask

    // -------------------------------------------------------------------------
    // Test Suite Tasks
    // -------------------------------------------------------------------------

    // TEST 1: Reset Initialization & Register Zero Check
    task run_test_reset_init;
        integer r;
        begin
            $display("\n--- [TEST 1] Reset initialization & REG zero check ---");
            apply_async_reset(3, 1'b1, 1'b0);
            for (r = 0; r < 16; r = r + 1) begin
                send_req(UNIT_REG, 3'b000, 64'hDEAD_BEEF_CAFE_0000, 64'hFFFF_FFFF_FFFF_FFFF, r[3:0], 1'b1, 1'b0);
            end
            stop_req();
            wait_all_drained();
        end
    endtask

    // TEST 2: Exhaustive ALU Opcodes, Boundary Table, & Unused Fields
    task run_test_alu;
        integer op;
        begin
            $display("\n--- [TEST 2] ALU operations, boundary values & unused opcodes ---");
            // Spec Page 9 Boundary Table (with junk upper bits & unused fields)
            send_req(UNIT_ALU, ALU_MUL,  64'hAAAA_BBBB_CCCC_00FF, 64'h1234_5678_9ABC_00FF, 4'hF, 1'b1, 1'b1); // 255*255 -> 16'hFE01
            send_req(UNIT_ALU, ALU_ADD,  64'hDEAD_0000_0000_00FF, 64'hBEEF_0000_0000_00FF, 4'hA, 1'b1, 1'b0); // 255+255 -> 16'h01FE
            send_req(UNIT_ALU, ALU_SUB,  64'hFFFF_FFFF_FFFF_FF00, 64'h5555_5555_5555_55FF, 4'h7, 1'b1, 1'b1); // 0-255   -> 16'hFF01
            send_req(UNIT_ALU, ALU_SUB4, 64'h1111_2222_3333_4400, 64'h9999_8888_7777_66FF, 4'h3, 1'b1, 1'b1); // 4*(0-255)->16'hFC04
            send_req(UNIT_ALU, ALU_SUB4, 64'h0000_0000_0000_00FF, 64'hFFFF_FFFF_FFFF_FF00, 4'hC, 1'b1, 1'b0); // 4*(255-0)->16'h03FC

            // Sweep all 8 opcodes (including unused 101 and 111) across corner pairs
            for (op = 0; op < 8; op = op + 1) begin
                send_req(UNIT_ALU, op[2:0], 64'd0,   64'd0,   4'h0, 1'b0, 1'b0);
                send_req(UNIT_ALU, op[2:0], 64'd255, 64'd255, 4'h1, 1'b1, 1'b1);
                send_req(UNIT_ALU, op[2:0], 64'd0,   64'd255, 4'h2, 1'b1, 1'b0);
                send_req(UNIT_ALU, op[2:0], 64'd255, 64'd0,   4'h3, 1'b0, 1'b1);
                send_req(UNIT_ALU, op[2:0], 64'hAA,  64'h55,  4'h4, 1'b1, 1'b1);
                send_req(UNIT_ALU, op[2:0], 64'd128, 64'd127, 4'h5, 1'b0, 1'b0);
                send_req(UNIT_ALU, op[2:0], 64'd1,   64'd2,   4'h6, 1'b1, 1'b0);
            end
            stop_req();
            wait_all_drained();
        end
    endtask

    // TEST 3: 64-Bit Adder Carry Propagation, Cin, Cout
    task run_test_adder;
        integer bit_pos;
        begin
            $display("\n--- [TEST 3] 64-bit Adder carry propagation, cin & cout ---");
            // Zero + Zero +/- cin
            send_req(UNIT_ADD, 3'b111, 64'h0000_0000_0000_0000, 64'h0000_0000_0000_0000, 4'hF, 1'b0, 1'b1);
            send_req(UNIT_ADD, 3'b101, 64'h0000_0000_0000_0000, 64'h0000_0000_0000_0000, 4'hA, 1'b1, 1'b1);

            // Full 64-bit carry ripple via cin=1 and via b=1
            send_req(UNIT_ADD, 3'b000, 64'hFFFF_FFFF_FFFF_FFFF, 64'h0000_0000_0000_0000, 4'h0, 1'b0, 1'b0);
            send_req(UNIT_ADD, 3'b000, 64'hFFFF_FFFF_FFFF_FFFF, 64'h0000_0000_0000_0000, 4'h0, 1'b1, 1'b0);
            send_req(UNIT_ADD, 3'b000, 64'h0000_0000_0000_0000, 64'hFFFF_FFFF_FFFF_FFFF, 4'h0, 1'b1, 1'b0);
            send_req(UNIT_ADD, 3'b000, 64'hFFFF_FFFF_FFFF_FFFF, 64'h0000_0000_0000_0001, 4'h0, 1'b0, 1'b0);

            // Max + Max +/- cin
            send_req(UNIT_ADD, 3'b010, 64'hFFFF_FFFF_FFFF_FFFF, 64'hFFFF_FFFF_FFFF_FFFF, 4'h2, 1'b0, 1'b1);
            send_req(UNIT_ADD, 3'b011, 64'hFFFF_FFFF_FFFF_FFFF, 64'hFFFF_FFFF_FFFF_FFFF, 4'h3, 1'b1, 1'b1);

            // Checkerboard & MSB boundaries
            send_req(UNIT_ADD, 3'b000, 64'hAAAA_AAAA_AAAA_AAAA, 64'h5555_5555_5555_5555, 4'h0, 1'b0, 1'b0);
            send_req(UNIT_ADD, 3'b000, 64'hAAAA_AAAA_AAAA_AAAA, 64'h5555_5555_5555_5555, 4'h0, 1'b1, 1'b0);
            send_req(UNIT_ADD, 3'b000, 64'h0000_0000_FFFF_FFFF, 64'h0000_0000_0000_0001, 4'h0, 1'b0, 1'b0);
            send_req(UNIT_ADD, 3'b000, 64'h7FFF_FFFF_FFFF_FFFF, 64'h0000_0000_0000_0001, 4'h0, 1'b0, 1'b0);
            send_req(UNIT_ADD, 3'b000, 64'h8000_0000_0000_0000, 64'h8000_0000_0000_0000, 4'h0, 1'b0, 1'b0);

            // Walking-bit carry propagation tests across all 64 bit positions
            for (bit_pos = 0; bit_pos < 64; bit_pos = bit_pos + 8) begin
                send_req(UNIT_ADD, 3'b000,
                         (64'h1 << bit_pos) - 64'd1,
                         64'h1 << bit_pos,
                         4'h0, 1'b1, 1'b0);
            end
            stop_req();
            wait_all_drained();
        end
    endtask

    // TEST 4: Register File Writes, Reads, Overwrites, & SLEEP Retention
    task run_test_reg_file;
        integer r;
        begin
            $display("\n--- [TEST 4] REG writes, reads, overwrites & SLEEP retention ---");
            // Write distinct values to all 16 registers (junk in upper req_a & req_b)
            for (r = 0; r < 16; r = r + 1) begin
                send_req(UNIT_REG, 3'b111, {48'hDEAD_BEEF_CAFE, 16'hA500 + r[15:0]}, 64'h1234_5678_9ABC_DEF0, r[3:0], 1'b1, 1'b1);
            end
            // Read all 16 back (junk in req_a, req_b, req_cin)
            for (r = 0; r < 16; r = r + 1) begin
                send_req(UNIT_REG, 3'b101, 64'hFFFF_FFFF_FFFF_FFFF, 64'hFFFF_FFFF_FFFF_FFFF, r[3:0], 1'b1, 1'b0);
            end
            stop_req();
            wait_all_drained();

            // Overwrite selected registers (verify write response returns 0 even when overwriting non-zero)
            send_req(UNIT_REG, 3'b000, 64'h0000_0000_0000_DEAD, 64'd0, 4'h0, 1'b0, 1'b1);
            send_req(UNIT_REG, 3'b000, 64'h0000_0000_0000_BEEF, 64'd0, 4'h5, 1'b0, 1'b1);
            send_req(UNIT_REG, 3'b000, 64'h0000_0000_0000_0000, 64'd0, 4'hA, 1'b0, 1'b1);
            send_req(UNIT_REG, 3'b000, 64'h0000_0000_0000_FFFF, 64'd0, 4'hF, 1'b0, 1'b1);
            stop_req();
            wait_all_drained();

            // Retention during prolonged SLEEP (idle + other FUs active while REG sleeps)
            idle_cycles(30);
            send_req(UNIT_ALU, ALU_MUL, 64'd200, 64'd150, 4'h5, 1'b1, 1'b1);
            send_req(UNIT_ADD, 3'b000, 64'h1234_5678_9ABC_DEF0, 64'h0FED_CBA9_8765_4321, 4'h0, 1'b1, 1'b1);
            send_req(UNIT_ALU, ALU_XOR, 64'h5A, 64'hA5, 4'hA, 1'b0, 1'b1);
            stop_req();
            wait_all_drained();

            // Verify all 16 registers retained exact values across SLEEP & other FU execution
            for (r = 0; r < 16; r = r + 1) begin
                send_req(UNIT_REG, 3'b000, 64'd0, 64'd0, r[3:0], 1'b0, 1'b0);
            end
            stop_req();
            wait_all_drained();
        end
    endtask

    // TEST 5: Wake-Up Latency & Consecutive Same/Different FU Requests
    task run_test_wakeup_and_consecutive;
        integer u;
        integer v;
        integer k;
        integer stall_cyc;
        integer prev_resp;
        begin
            $display("\n--- [TEST 5] Wake-up latency & consecutive same/different FU tests ---");
            // 5a. Measure isolated single-request latency for each FU
            for (u = 0; u < 3; u = u + 1) begin
                if (u == 0)
                    send_single_and_wait(UNIT_ALU, ALU_ADD, 64'd42, 64'd58, 4'h0, 1'b0, 1'b0);
                else if (u == 1)
                    send_single_and_wait(UNIT_ADD, 3'b000, 64'd1000, 64'd2000, 4'h0, 1'b1, 1'b0);
                else
                    send_single_and_wait(UNIT_REG, 3'b000, 64'd0, 64'd0, 4'h5, 1'b0, 1'b0);

                iso_lat_min[u] = last_resp_latency;
                $display("[INFO] Isolated latency for unit %0d = %0d cycles", u, last_resp_latency);
            end

            // 5b. Consecutive queued requests to the SAME FU (proves every request wakes anew)
            for (u = 0; u < 3; u = u + 1) begin
                for (k = 0; k < 3; k = k + 1) begin
                    if (u == 0)
                        send_req(UNIT_ALU, ALU_ADD, 64'd10 + k, 64'd20 + k, 4'h0, 1'b0, 1'b0);
                    else if (u == 1)
                        send_req(UNIT_ADD, 3'b000, 64'd100 + k, 64'd200 + k, 4'h0, k[0], 1'b0);
                    else
                        send_req(UNIT_REG, 3'b000, 64'd0, 64'd0, k[3:0], 1'b0, 1'b0);
                end
                stop_req();

                // Wait for all 3 responses; check inter-response gap for 2nd and 3rd
                stall_cyc = 0;
                while (sb_count > 0) begin
                    prev_resp = total_responses;
                    @(posedge clk);
                    #5;
                    if (total_responses == prev_resp)
                        stall_cyc = stall_cyc + 1;
                    else
                        stall_cyc = 0;
                    if (stall_cyc > DEADLOCK_CYCLE_LIM)
                        fail_now("Deadlock waiting for consecutive same-FU burst");

                    if (prev_resp_valid && (sb_count < 2)) begin
                        if (last_resp_gap < (iso_lat_min[u] - 2)) begin
                            $display("[FAIL] t=%0t ps: Same-FU consecutive gap=%0d too short vs isolated=%0d (wake-up skipped!)",
                                     $time, last_resp_gap, iso_lat_min[u]);
                            errors = errors + 1;
                        end
                    end
                end
                repeat (2) @(posedge clk);
                #5;
            end

            // 5c. All 6 cross-FU transitions (u -> v, u != v)
            for (u = 0; u < 3; u = u + 1) begin
                for (v = 0; v < 3; v = v + 1) begin
                    if (u != v) begin
                        send_req(u[1:0], ALU_XOR, 64'd111, 64'd222, 4'h1, 1'b0, 1'b0);
                        send_req(v[1:0], ALU_MUL, 64'd13,  64'd17,  4'h2, 1'b1, 1'b0);
                        stop_req();
                        wait_all_drained();
                    end
                end
            end
        end
    endtask

    // TEST 6: FIFO States, Simultaneous Enqueue/Dequeue, Backpressure, Wraparound
    task run_test_fifo_and_backpressure;
        integer i;
        integer bp_before;
        reg [1:0] u_sel;
        begin
            $display("\n--- [TEST 6] FIFO empty/partial/full, backpressure, simultaneous enq/deq & wraparound ---");

            // 6a. Partially full (2 back-to-back requests -> simultaneous enq/deq at cycle 2, FIFO occupancy 1)
            send_req(UNIT_ALU, ALU_ADD, 64'd11, 64'd22, 4'h0, 1'b0, 1'b0);
            send_req(UNIT_ADD, 3'b000, 64'd33, 64'd44, 4'h0, 1'b1, 1'b0);
            stop_req();
            if (req_ready !== 1'b1) begin
                $display("[FAIL] t=%0t ps: req_ready should be 1 with only 1 in service + 1 in FIFO", $time);
                errors = errors + 1;
            end
            wait_all_drained();

            // 6b. Fill system to 4 outstanding (1 in service + 3 in FIFO) & verify immediate backpressure
            send_req(UNIT_ADD, 3'b000, 64'd1001, 64'd2002, 4'h0, 1'b0, 1'b0); // Req 0 -> will enter service
            send_req(UNIT_ALU, ALU_MUL, 64'd12,   64'd13,   4'h0, 1'b0, 1'b0); // Req 1 -> FIFO slot 0
            send_req(UNIT_REG, 3'b000, 64'hBEEF,  64'd0,    4'hE, 1'b0, 1'b1); // Req 2 -> FIFO slot 1
            send_req(UNIT_REG, 3'b000, 64'd0,     64'd0,    4'hE, 1'b0, 1'b0); // Req 3 -> FIFO slot 2 (FULL!)

            if (sb_count != 4) begin
                $display("[FAIL] t=%0t ps: Expected 4 outstanding requests, got sb_count=%0d", $time, sb_count);
                errors = errors + 1;
            end
            if (req_ready !== 1'b0) begin
                $display("[FAIL] t=%0t ps: req_ready=%b when system has 4 outstanding (FIFO full)!", $time, req_ready);
                errors = errors + 1;
            end

            // 6c. Hold Req 4 under backpressure & continue for 15 total back-to-back requests (5x FIFO wraparound)
            bp_before = backpressure_cycles;
            for (i = 0; i < 15; i = i + 1) begin
                case (i % 3)
                    0: u_sel = UNIT_ALU;
                    1: u_sel = UNIT_ADD;
                    default: u_sel = UNIT_REG;
                endcase
                send_req(u_sel, i[2:0], 64'h1000_0000 + i, 64'h0000_0001 + i, i[3:0], i[0], i[1]);
            end
            stop_req();
            wait_all_drained();

            if (backpressure_cycles <= bp_before) begin
                $display("[FAIL] Backpressure was never observed during 19-request full-FIFO burst!");
                errors = errors + 1;
            end
        end
    endtask

    // TEST 7: Reset During Wake-Up, Execute, and Response (With Queued Requests)
    task run_test_resets;
        integer wait_resp_cyc;
        begin
            $display("\n--- [TEST 7] Async reset during WAKE, EXECUTE & RESPOND with pending FIFO requests ---");

            // 7a. Write sentinel R[7]=0xA1B2, drain, then reset early in WAKE (2 cycles after accept) with full FIFO
            send_single_and_wait(UNIT_REG, 3'b000, 64'hA1B2, 64'd0, 4'h7, 1'b0, 1'b1);
            send_req(UNIT_ALU, ALU_ADD, 64'd5, 64'd6, 4'h0, 1'b0, 1'b0);
            send_req(UNIT_ADD, 3'b000, 64'd7, 64'd8, 4'h0, 1'b0, 1'b0);
            send_req(UNIT_REG, 3'b000, 64'hBAD1, 64'd0, 4'h7, 1'b0, 1'b1);
            send_req(UNIT_REG, 3'b000, 64'd0, 64'd0, 4'h7, 1'b0, 1'b0);
            stop_req();
            idle_cycles(2); // Early WAKE, 3 pending in FIFO
            apply_async_reset(2, 1'b1, 1'b0);
            idle_cycles(25); // Must produce zero stale responses
            send_single_and_wait(UNIT_REG, 3'b000, 64'd0, 64'd0, 4'h7, 1'b0, 1'b0); // Verify R[7]==0

            // 7b. Reset near end of WAKE (cycle 9-10) with pending requests
            send_req(UNIT_ADD, 3'b000, 64'd111, 64'd222, 4'h0, 1'b1, 1'b0);
            send_req(UNIT_ALU, ALU_MUL, 64'd99,  64'd88,  4'h0, 1'b0, 1'b0);
            send_req(UNIT_REG, 3'b000, 64'h7777, 64'd0,   4'h3, 1'b0, 1'b1);
            stop_req();
            idle_cycles(8); // Total 10 cycles after accept -> boundary of WAKE->ACTIVE
            apply_async_reset(2, 1'b1, 1'b1);
            idle_cycles(25);

            // 7c. Write sentinel R[8]=0xCAFE, drain, then reset during EXECUTE with pending FIFO write
            send_single_and_wait(UNIT_REG, 3'b000, 64'hCAFE, 64'd0, 4'h8, 1'b0, 1'b1);
            send_req(UNIT_ADD, 3'b000, 64'hFFFF_0000_0000_0001, 64'd2, 4'h0, 1'b0, 1'b0);
            send_req(UNIT_REG, 3'b000, 64'h1234, 64'd0, 4'h8, 1'b0, 1'b1);
            send_req(UNIT_ALU, ALU_XOR, 64'hAA, 64'h55, 4'h0, 1'b0, 1'b0);
            send_req(UNIT_REG, 3'b000, 64'd0, 64'd0, 4'h8, 1'b0, 1'b0);
            stop_req();
            idle_cycles(9); // Inside EXECUTE (after wake-up, before ADD finishes)
            apply_async_reset(2, 1'b0, 1'b1);
            idle_cycles(25);
            send_single_and_wait(UNIT_REG, 3'b000, 64'd0, 64'd0, 4'h8, 1'b0, 1'b0); // Verify R[8]==0

            // 7d. Reset right on resp_valid == 1 with a 2nd request waiting in FIFO
            send_req(UNIT_REG, 3'b000, 64'h55AA, 64'd0, 4'h2, 1'b0, 1'b1);
            send_req(UNIT_ALU, ALU_ADD, 64'd1, 64'd2, 4'h0, 1'b0, 1'b0);
            stop_req();
            wait_resp_cyc = 0;
            while (resp_valid !== 1'b1) begin
                wait_resp_cyc = wait_resp_cyc + 1;
                if (wait_resp_cyc > DEADLOCK_CYCLE_LIM) begin
                    fail_now("Deadlock waiting for resp_valid in Test 7d");
                end
                @(posedge clk);
                #1;
            end
            // Assert reset asynchronously while resp_valid is high
            apply_async_reset(2, 1'b0, 1'b1);
            idle_cycles(25); // 2nd queued request must be canceled
        end
    endtask

    // TEST 8: Randomized Request Stress Sequences (Continuous + Mid-Stream Resets)
    task run_test_randomized;
        integer i;
        integer gap;
        reg [1:0]  r_unit;
        reg [2:0]  r_op;
        reg [63:0] r_a;
        reg [63:0] r_b;
        reg [3:0]  r_addr;
        reg        r_cin;
        reg        r_wr;
        reg [31:0] hi_a;
        reg [31:0] lo_a;
        reg [31:0] hi_b;
        reg [31:0] lo_b;
        begin
            $display("\n--- [TEST 8] Randomized request sequences (240 continuous + 90 w/ resets) ---");

            // 8a. 240 randomized requests with mixed bursts & idle gaps
            for (i = 0; i < 240; i = i + 1) begin
                prng_state = next_lcg(prng_state);
                r_unit = prng_state[31:16] % 16'd3;
                prng_state = next_lcg(prng_state);
                r_op   = prng_state[2:0];
                r_addr = prng_state[7:4];
                r_cin  = prng_state[8];
                r_wr   = prng_state[9];

                prng_state = next_lcg(prng_state); hi_a = prng_state;
                prng_state = next_lcg(prng_state); lo_a = prng_state;
                prng_state = next_lcg(prng_state); hi_b = prng_state;
                prng_state = next_lcg(prng_state); lo_b = prng_state;

                // Mix boundary 64-bit / 8-bit values with full random operands
                case (i % 10)
                    0: begin r_a = 64'hFFFF_FFFF_FFFF_FFFF; r_b = {hi_b, lo_b}; end
                    1: begin r_a = {hi_a, 8'hFF};           r_b = {hi_b, 8'hFF}; end
                    2: begin r_a = 64'd0;                   r_b = {hi_b, 8'hFF}; end
                    default: begin r_a = {hi_a, lo_a};      r_b = {hi_b, lo_b}; end
                endcase

                send_req(r_unit, r_op, r_a, r_b, r_addr, r_cin, r_wr);

                // Randomly burst (keep req_valid high) or pause
                prng_state = next_lcg(prng_state);
                if (prng_state[31:29] == 3'b000) begin
                    stop_req();
                    gap = 1 + prng_state[2:0];
                    idle_cycles(gap);
                end
            end
            stop_req();
            wait_all_drained();

            // 8b. 90 randomized requests with 3 mid-stream async resets
            for (i = 0; i < 90; i = i + 1) begin
                prng_state = next_lcg(prng_state);
                r_unit = prng_state[31:16] % 16'd3;
                prng_state = next_lcg(prng_state);
                r_op   = prng_state[2:0];
                r_addr = prng_state[7:4];
                r_cin  = prng_state[8];
                r_wr   = prng_state[9];
                prng_state = next_lcg(prng_state); hi_a = prng_state;
                prng_state = next_lcg(prng_state); lo_a = prng_state;
                prng_state = next_lcg(prng_state); hi_b = prng_state;
                prng_state = next_lcg(prng_state); lo_b = prng_state;

                send_req(r_unit, r_op, {hi_a, lo_a}, {hi_b, lo_b}, r_addr, r_cin, r_wr);

                if (i == 22 || i == 51 || i == 74) begin
                    stop_req();
                    idle_cycles((i % 11) + 1);
                    apply_async_reset(2, 1'b1, 1'b1);
                    idle_cycles(15);
                end
            end
            stop_req();
            wait_all_drained();
        end
    endtask

    // TEST 9: Deterministic 300-Request Power-Evaluation Workload (Spec Page 8)
    //   - 300 requests (100 per FU: ALU, ADD, REG)
    //   - Cycles ALU opcodes 0-7
    //   - Alternates REG writes and reads
    //   - Fixed documented PRNG seed (32'h216A2026)
    //   - Excludes reset from measurement interval; includes all wake/exec cycles
    task run_power_workload_300;
        integer     i;
        integer     alu_idx;
        integer     reg_idx;
        reg  [31:0] pwr_rng;
        reg  [1:0]  w_unit;
        reg  [2:0]  w_op;
        reg  [63:0] w_a;
        reg  [63:0] w_b;
        reg  [3:0]  w_addr;
        reg         w_cin;
        reg         w_wr;
        reg  [31:0] hi_a;
        reg  [31:0] lo_a;
        reg  [31:0] hi_b;
        reg  [31:0] lo_b;
        integer     resp_before;
        integer     elapsed_cyc;
        integer     stall_cyc;
        integer     prev_resp;
        time        meas_dur;
        begin
            $display("\n--- [TEST 9] Reproducible 300-request power workload (seed=32'h216A2026) ---");
            apply_async_reset(3, 1'b0, 1'b0);

            pwr_rng     = 32'h216A2026;
            alu_idx     = 0;
            reg_idx     = 0;
            resp_before = total_responses;

            if (vcd_enabled) begin
                $dumpon;
            end
            pwr_start_time  = $time;
            pwr_start_cycle = sim_cycle;

            for (i = 0; i < 300; i = i + 1) begin
                pwr_rng = next_lcg(pwr_rng); hi_a = pwr_rng;
                pwr_rng = next_lcg(pwr_rng); lo_a = pwr_rng;
                pwr_rng = next_lcg(pwr_rng); hi_b = pwr_rng;
                pwr_rng = next_lcg(pwr_rng); lo_b = pwr_rng;
                pwr_rng = next_lcg(pwr_rng);

                w_a    = {hi_a, lo_a};
                w_b    = {hi_b, lo_b};
                w_addr = pwr_rng[3:0];
                w_cin  = pwr_rng[4];

                case (i % 3)
                    0: begin
                        w_unit  = UNIT_ALU;
                        w_op    = alu_idx[2:0];
                        w_wr    = 1'b0;
                        alu_idx = alu_idx + 1;
                    end
                    1: begin
                        w_unit  = UNIT_ADD;
                        w_op    = 3'b000;
                        w_wr    = 1'b0;
                    end
                    default: begin
                        w_unit  = UNIT_REG;
                        w_op    = 3'b000;
                        w_wr    = ~reg_idx[0]; // Alternate write (even) and read (odd)
                        reg_idx = reg_idx + 1;
                    end
                endcase

                send_req(w_unit, w_op, w_a, w_b, w_addr, w_cin, w_wr);
            end
            stop_req();
            stall_cyc = 0;
            while (sb_count > 0) begin
                prev_resp = total_responses;
                @(posedge clk);
                #5;
                if (total_responses == prev_resp)
                    stall_cyc = stall_cyc + 1;
                else
                    stall_cyc = 0;
                if (stall_cyc > DEADLOCK_CYCLE_LIM)
                    fail_now("Deadlock during Test 9 power workload");
            end

            pwr_end_time  = $time;
            pwr_end_cycle = sim_cycle;
            if (vcd_enabled) begin
                $dumpoff;
            end
            repeat (2) @(posedge clk);
            #5;

            elapsed_cyc = pwr_end_cycle - pwr_start_cycle;
            meas_dur    = pwr_end_time - pwr_start_time;
            $display("[POWER] Completed requests   = %0d", total_responses - resp_before);
            $display("[POWER] Measurement interval = %0t ps to %0t ps (duration = %0t ps)",
                     pwr_start_time, pwr_end_time, meas_dur);
            $display("[POWER] Elapsed clock cycles = %0d (at %0d ps/cycle)",
                     elapsed_cyc, CLK_PERIOD_PS);
        end
    endtask

    // -------------------------------------------------------------------------
    // Main Verification Entry Point
    // -------------------------------------------------------------------------
    initial begin
        clk               = 1'b0;
        reset_n           = 1'b0;
        req_valid         = 1'b0;
        req_unit          = 2'b00;
        req_opcode        = 3'b000;
        req_a             = 64'd0;
        req_b             = 64'd0;
        req_addr          = 4'd0;
        req_cin           = 1'b0;
        req_write         = 1'b0;

        test_passed       = 1'b0;
        errors            = 0;
        total_accepted    = 0;
        total_responses   = 0;
        total_canceled    = 0;
        reg_wr_cnt        = 0;
        reg_rd_cnt        = 0;
        backpressure_cycles = 0;
        b2b_accept_cnt    = 0;
        max_inflight_seen = 0;
        reset_active_cnt  = 0;
        next_req_id       = 1;
        last_resp_gap     = 0;
        last_resp_latency = 0;
        prng_state        = 32'h216A2026;

        for (idx = 0; idx < 3; idx = idx + 1) begin
            unit_cnt[idx]    = 0;
            iso_lat_min[idx] = 0;
        end
        for (idx = 0; idx < 8; idx = idx + 1) begin
            alu_op_cnt[idx] = 0;
        end

        vcd_enabled = $test$plusargs("VCD");
        power_only  = $test$plusargs("POWER_ONLY");

        if (vcd_enabled) begin
            $dumpfile("project_top_power.vcd");
            $dumpvars(0, tb_Project_Top.dut);
            $dumpoff;
            $display("[INFO] VCD capture enabled for Test 9 (project_top_power.vcd)");
        end

        $display("================================================================");
        $display(" ECEM216A Fall 2026 - Project_Top Self-Checking Verification");
        $display(" CLK_PERIOD = %0d ps | WAKE_CYCLES = %0d | FIFO_DEPTH = %0d",
                 CLK_PERIOD_PS, WAKE_CYCLES, FIFO_DEPTH);
        $display("================================================================");

        if (!power_only) begin
            run_test_reset_init();
            run_test_alu();
            run_test_adder();
            run_test_reg_file();
            run_test_wakeup_and_consecutive();
            run_test_fifo_and_backpressure();
            run_test_resets();
            run_test_randomized();
        end

        run_power_workload_300();

        // ---------------------------------------------------------------------
        // Final Coverage & Consistency Audit
        // ---------------------------------------------------------------------
        if (sb_count != 0) begin
            $display("[FAIL] Simulation ended with %0d unresponded request(s)!", sb_count);
            errors = errors + 1;
        end
        if (total_accepted == 0) begin
            $display("[FAIL] No requests were accepted!");
            errors = errors + 1;
        end
        if (!power_only) begin
            if ((total_responses + total_canceled) != total_accepted) begin
                $display("[FAIL] Accounting mismatch: accepted=%0d != responses(%0d) + canceled(%0d)",
                         total_accepted, total_responses, total_canceled);
                errors = errors + 1;
            end
            for (idx = 0; idx < 3; idx = idx + 1) begin
                if (unit_cnt[idx] < 100) begin
                    $display("[FAIL] Coverage gap: unit %0d executed only %0d times", idx, unit_cnt[idx]);
                    errors = errors + 1;
                end
            end
            for (idx = 0; idx < 8; idx = idx + 1) begin
                if (alu_op_cnt[idx] == 0) begin
                    $display("[FAIL] Coverage gap: ALU opcode %03b never executed", idx[2:0]);
                    errors = errors + 1;
                end
            end
            if (reg_wr_cnt == 0 || reg_rd_cnt == 0) begin
                $display("[FAIL] Coverage gap: REG writes=%0d reads=%0d", reg_wr_cnt, reg_rd_cnt);
                errors = errors + 1;
            end
            if (backpressure_cycles == 0) begin
                $display("[FAIL] Coverage gap: FIFO full / backpressure never exercised");
                errors = errors + 1;
            end
            if (b2b_accept_cnt == 0) begin
                $display("[FAIL] Coverage gap: Back-to-back request acceptance never exercised");
                errors = errors + 1;
            end
            if (max_inflight_seen < MAX_INFLIGHT) begin
                $display("[FAIL] Coverage gap: Max outstanding=%0d (expected %0d)",
                         max_inflight_seen, MAX_INFLIGHT);
                errors = errors + 1;
            end
            if (reset_active_cnt < 3) begin
                $display("[FAIL] Coverage gap: Mid-flight reset count=%0d (expected >=3)",
                         reset_active_cnt);
                errors = errors + 1;
            end
        end else begin
            if (total_responses != 300 || total_accepted != 300) begin
                $display("[FAIL] Power workload expected 300/300 accepted/responses, got %0d/%0d",
                         total_accepted, total_responses);
                errors = errors + 1;
            end
        end

        $display("\n================================================================");
        $display(" Verification Summary:");
        $display("   Total accepted     : %0d", total_accepted);
        $display("   Total responses    : %0d (canceled by reset: %0d)", total_responses, total_canceled);
        $display("   Per-FU counts      : ALU=%0d, ADD=%0d, REG=%0d (wr=%0d, rd=%0d)",
                 unit_cnt[0], unit_cnt[1], unit_cnt[2], reg_wr_cnt, reg_rd_cnt);
        $display("   Max outstanding    : %0d (FIFO=%0d + 1 in-service)", max_inflight_seen, FIFO_DEPTH);
        $display("   Back-to-back accepts: %0d | Backpressure cycles: %0d",
                 b2b_accept_cnt, backpressure_cycles);
        $display("   Mid-flight resets  : %0d", reset_active_cnt);
        if (!power_only) begin
            $display("   Isolated accept->resp cycles: ALU=%0d, ADD=%0d, REG=%0d",
                     iso_lat_min[0], iso_lat_min[1], iso_lat_min[2]);
        end
        $display("   Errors             : %0d", errors);

        if (errors == 0) begin
            test_passed = 1'b1;
            $display("   STATUS             : PASS");
        end else begin
            test_passed = 1'b0;
            $display("   STATUS             : FAIL");
        end
        $display("================================================================\n");

        $finish;
    end

    // Global Deadlock Watchdog (100 ms = 100,000,000 ps >> ~10 us test duration)
    initial begin
        #100000000;
        fail_now("Global simulation timeout reached (possible deadlock)");
    end

endmodule

`default_nettype wire
