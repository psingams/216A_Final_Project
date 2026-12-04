`timescale 1ps/1ps
`default_nettype none

module tb_power_controller_optimized;
    localparam integer WAKE_CYCLES = 10;
    reg clk;
    reg reset_n;
    reg [2:0] wake_req;
    reg [2:0] sleep_req;
    wire [2:0] fu_active, fu_waking;
    // The ModelSim batch script checks this flag after simulation stops.
    reg test_passed;

    power_controller_optimized #(.WAKE_CYCLES(WAKE_CYCLES)) dut (
        .clk(clk), .reset_n(reset_n), .wake_req(wake_req),
        .sleep_req(sleep_req), .fu_active(fu_active), .fu_waking(fu_waking)
    );

    // Project clock: 600 ps. Drive on falling edges, inspect after NBA updates.
    always #300 clk = ~clk;

    // Independent black-box reference: remember an absolute due edge rather
    // than duplicating either DUT's countdown or its state encoding.
    integer edge_number;
    integer model_owner;
    integer active_due;
    integer checked;
    integer wakes [0:2];
    integer activations [0:2];
    integer sleeps [0:2];
    integer reset_in_waking;
    integer reset_in_active;
    integer busy_wakes;
    integer invalid_wakes;
    integer conflicts;
    reg [2:0] expected_active;
    reg [2:0] expected_waking;
    reg [2:0] occupied;
    integer selected;
    integer k;

    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            if (|expected_waking) reset_in_waking = reset_in_waking + 1;
            if (|expected_active) reset_in_active = reset_in_active + 1;
            model_owner = -1;
            active_due = -1;
            expected_active = 0;
            expected_waking = 0;
        end else begin
            edge_number = edge_number + 1;
            if (model_owner < 0) begin
                selected = -1;
                case (wake_req)
                    3'b000: selected = -1;
                    3'b001: selected = 0;
                    3'b010: selected = 1;
                    3'b100: selected = 2;
                    default: invalid_wakes = invalid_wakes + 1;
                endcase
                if (selected >= 0) begin
                    if (sleep_req[selected]) begin
                        conflicts = conflicts + 1;
                    end else begin
                        model_owner = selected;
                        active_due = edge_number + WAKE_CYCLES;
                        expected_waking = 3'b001 << selected;
                        wakes[selected] = wakes[selected] + 1;
                    end
                end
            end else begin
                if (|wake_req) busy_wakes = busy_wakes + 1;
                if (sleep_req[model_owner]) begin
                    sleeps[model_owner] = sleeps[model_owner] + 1;
                    model_owner = -1;
                    active_due = -1;
                    expected_active = 0;
                    expected_waking = 0;
                end else if ((|expected_waking) &&
                             (edge_number == active_due)) begin
                    expected_active = expected_waking;
                    expected_waking = 0;
                    activations[model_owner] = activations[model_owner] + 1;
                end
            end
        end

        #1;
        checked = checked + 1;
        if ((fu_active !== expected_active) ||
            (fu_waking !== expected_waking)) begin
            $display("FAIL t=%0t edge=%0d reset_n=%b wake=%b sleep=%b",
                     $time, edge_number, reset_n, wake_req, sleep_req);
            $display("  expected active=%b waking=%b (due edge %0d)",
                     expected_active, expected_waking, active_due);
            $display("  actual active=%b waking=%b", fu_active, fu_waking);
            fail("Power-controller scoreboard mismatch");
        end
        occupied = fu_active | fu_waking;
        if ((|(fu_active & fu_waking)) ||
            ((occupied != 0) && (occupied != 1) &&
             (occupied != 2) && (occupied != 4)))
            fail("More than one logical FU state occupied");
    end

    // Standard Verilog failure handler. The .do script checks test_passed
    // after simulation ends, since a simulator stop alone is not a pass.
    task fail;
        input [1023:0] message;
        begin
            test_passed = 1'b0;
            $display("FAIL at t=%0t: %0s", $time, message);
            $finish;
        end
    endtask

    task tick;
        input [2:0] wake;
        input [2:0] sleep;
        begin
            @(negedge clk);
            wake_req = wake;
            sleep_req = sleep;
            @(posedge clk);
            #2;
        end
    endtask

    task idle;
        input integer cycles;
        integer j;
        begin
            for (j = 0; j < cycles; j = j + 1)
                tick(3'b000, 3'b000);
        end
    endtask

    task expect_status;
        input [2:0] active;
        input [2:0] waking;
        begin
            if ((fu_active !== active) || (fu_waking !== waking))
                fail("Directed status check failed");
        end
    endtask

    // Assert and release reset between edges. Keep nonzero commands present
    // while reset is held to check that they cannot start a wake-up.
    task async_reset;
        begin
            @(negedge clk);
            #73;
            reset_n = 0;
            wake_req = 3'b111;
            sleep_req = 3'b111;
            #2;
            expect_status(0, 0);  // No rising clock edge has occurred.
            repeat (2) @(posedge clk);
            #2;
            expect_status(0, 0);
            @(negedge clk);
            #71;
            wake_req = 0;
            sleep_req = 0;
            reset_n = 1;
            #2;
            expect_status(0, 0);
            idle(1);
        end
    endtask

    // Literal checks around the boundary supplement the reference model.
    task complete_wake;
        input integer unit_id;
        integer j;
        reg [2:0] mask;
        begin
            mask = 3'b001 << unit_id;
            tick(mask, 0);            // Edge n: enter WAKING.
            expect_status(0, mask);
            for (j = 1; j < WAKE_CYCLES; j = j + 1) begin
                tick(0, 0);          // Edges n+1 through n+9 (default).
                expect_status(0, mask);
            end
            tick(0, 0);              // Edge n+10: enter ACTIVE.
            expect_status(mask, 0);
        end
    endtask

    function [31:0] next_random;
        input [31:0] current;
        begin
            next_random = current * 32'd1664525 + 32'd1013904223;
        end
    endfunction

    integer u, v, age, i, j, hold_cycles;
    reg [2:0] mask, other, rand_wake, rand_sleep;
    reg [31:0] rng;

    initial begin
        clk = 1'b0;
        reset_n = 1'b1;
        wake_req = 3'b000;
        sleep_req = 3'b000;
        test_passed = 1'b0;
        edge_number = 0;
        model_owner = -1;
        active_due = -1;
        checked = 0;
        reset_in_waking = 0;
        reset_in_active = 0;
        busy_wakes = 0;
        invalid_wakes = 0;
        conflicts = 0;
        expected_active = 0;
        expected_waking = 0;
        rng = 32'h216A2026;

        for (k = 0; k < 3; k = k + 1) begin
            wakes[k] = 0;
            activations[k] = 0;
            sleeps[k] = 0;
        end
        if (WAKE_CYCLES < 1) fail("WAKE_CYCLES must be positive");
        if ($test$plusargs("vcd")) begin
            $dumpfile("power_controller.vcd");
            $dumpvars(0, tb_power_controller_optimized);
        end
        $display("Power-block verification: WAKE_CYCLES=%0d seed=216A2026", WAKE_CYCLES);

        async_reset;
        idle(5);
        expect_status(0, 0);

        $display("TEST exact wake timing, active hold, sleep, all FU pairs");
        for (u = 0; u < 3; u = u + 1) begin
            for (v = 0; v < 3; v = v + 1) begin
                complete_wake(u);
                idle(4);
                expect_status(3'b001 << u, 0);
                tick(0, 3'b001 << u);
                expect_status(0, 0);
                // Earliest next wake: next edge, including the same FU.
                complete_wake(v);
                tick(0, 3'b001 << v);
            end
        end

        $display("TEST asynchronous reset at every wake age and while active");
        for (u = 0; u < 3; u = u + 1) begin
            for (age = 0; age < WAKE_CYCLES; age = age + 1) begin
                tick(3'b001 << u, 0);
                idle(age);
                async_reset;
                idle(WAKE_CYCLES + 1);  // A canceled timer must never finish.
                expect_status(0, 0);
            end
            complete_wake(u);
            async_reset;
            idle(WAKE_CYCLES + 1);
        end

        $display("TEST command priority, invalid wakes, cancellation, busy wakes");
        tick(3'b011, 0);
        tick(3'b101, 0);
        tick(3'b110, 0);
        tick(3'b111, 0);
        expect_status(0, 0);
        for (u = 0; u < 3; u = u + 1) begin
            mask = 3'b001 << u;
            other = 3'b001 << ((u + 1) % 3);
            tick(mask, mask);  // Idle conflict: sleep wins for this FU.
            expect_status(0, 0);
            for (age = 0; age < WAKE_CYCLES; age = age + 1) begin
                tick(mask, 0);
                idle(age);
                tick(other, mask);  // Cancel; competing wake is ignored.
                expect_status(0, 0);
                idle(WAKE_CYCLES + 1);
            end
            tick(mask, 0);
            for (j = 1; j <= WAKE_CYCLES; j = j + 1)
                tick(mask, other);  // Repeated wake must not restart timer.
            expect_status(mask, 0);
            tick(other, other);      // Unrelated sleep cannot affect owner.
            expect_status(mask, 0);
            tick(mask, mask);        // Active conflict: sleep wins.
            expect_status(0, 0);
            idle(WAKE_CYCLES + 1);   // Busy wake commands were not queued.
            expect_status(0, 0);
        end

        $display("TEST 300 deterministic transactions with busy-command noise");
        for (i = 0; i < 300; i = i + 1) begin
            rng = next_random(rng);
            u = rng[31:16] % 3;
            mask = 3'b001 << u;
            other = 3'b001 << ((u + 1) % 3);
            idle(rng[3:2]);
            tick(mask, 0);
            for (j = 1; j <= WAKE_CYCLES; j = j + 1) begin
                rng = next_random(rng);
                rand_wake = rng[31] ? (3'b001 << (rng[23:16] % 3)) : 3'b000;
                rand_sleep = rng[30] ? other : 3'b000;
                tick(rand_wake, rand_sleep);
            end
            expect_status(mask, 0);
            rng = next_random(rng);
            hold_cycles = 1 + rng[7:4];
            for (j = 0; j < hold_cycles; j = j + 1)
                tick(other, other);
            tick(0, mask);
            expect_status(0, 0);
        end

        $display("TEST 2000 raw random command cycles, including resets");
        for (i = 0; i < 2000; i = i + 1) begin
            rng = next_random(rng);
            case (rng[31:28])
                0: rand_wake = rng[10:8];
                1, 2, 3: rand_wake = 3'b001 << (rng[23:16] % 3);
                default: rand_wake = 0;
            endcase
            rand_sleep = (rng[27:24] == 0) ? rng[6:4] : 3'b000;
            tick(rand_wake, rand_sleep);
            if ((i % 127) == 0) async_reset;
        end
        async_reset;
        idle(WAKE_CYCLES + 2);
        expect_status(0, 0);

        for (u = 0; u < 3; u = u + 1) begin
            $display("COVER FU=%0d wakes=%0d active=%0d sleep=%0d",
                     u, wakes[u], activations[u], sleeps[u]);
            if ((wakes[u] == 0) || (activations[u] == 0) || (sleeps[u] == 0))
                fail("Missing FU transition coverage");
        end
        $display("COVER reset_waking=%0d reset_active=%0d busy_wake=%0d invalid_wake=%0d conflict=%0d",
                 reset_in_waking, reset_in_active, busy_wakes, invalid_wakes, conflicts);
        if ((reset_in_waking < 3 * WAKE_CYCLES) || (reset_in_active < 3) ||
            (busy_wakes == 0) || (invalid_wakes < 4) || (conflicts < 3))
            fail("Missing command/reset coverage");
        test_passed = 1'b1;
        $display("PASS: optimized controller matches the reference; %0d checks", checked);
        $finish;
    end

    initial begin
        #30000000;
        fail("TIMEOUT: testbench did not complete");
    end
endmodule

`default_nettype wire
