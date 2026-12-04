`timescale 1ns / 1ps

module tb_reg_file;

    // Clock period = 600 ps (0.6 ns -> half period = 0.3 ns)
    localparam CLK_PERIOD = 0.6;

    reg         clk;
    reg         reset_n;
    reg         start;
    reg         write;
    reg  [3:0]  addr;
    reg  [15:0] wdata;
    wire        done;
    wire [15:0] rdata;

    // Shadow model for self-checking
    reg [15:0] expected_mem [0:15];
    integer i;
    integer errors;

    // Instantiate Device Under Test (DUT)
    reg_file dut (
        .clk     (clk),
        .reset_n (reset_n),
        .start   (start),
        .write   (write),
        .addr    (addr),
        .wdata   (wdata),
        .done    (done),
        .rdata   (rdata)
    );

    // Clock generation (600 ps period)
    initial begin
        clk = 1'b0;
        forever #(CLK_PERIOD / 2.0) clk = ~clk;
    end

    // Task: Reset DUT and clear shadow memory
    task apply_reset;
        begin
            reset_n = 1'b0;
            start   = 1'b0;
            write   = 1'b0;
            addr    = 4'h0;
            wdata   = 16'h0000;
            for (i = 0; i < 16; i = i + 1) begin
                expected_mem[i] = 16'h0000;
            end
            #(CLK_PERIOD * 2.5);
            @(negedge clk);
            reset_n = 1'b1;
            @(posedge clk);
        end
    endtask

    // Task: Perform a synchronous write and check done/rdata
    task do_write(input [3:0] w_addr, input [15:0] data);
        begin
            @(negedge clk);
            start = 1'b1;
            write = 1'b1;
            addr  = w_addr;
            wdata = data;

            @(posedge clk); // DUT samples inputs here
            #0.01;
            @(negedge clk);
            // Deassert start after 1 cycle
            start = 1'b0;
            write = 1'b0;
            addr  = 4'h0;
            wdata = 16'h0000;

            // Check outputs prior to next rising edge (registered on previous posedge)
            if (done !== 1'b1) begin
                $display("[ERROR] %0t ns: Write to addr %0d failed to assert done.", $realtime, w_addr);
                errors = errors + 1;
            end
            if (rdata !== 16'h0000) begin
                $display("[ERROR] %0t ns: Write to addr %0d expected rdata=0x0000, got 0x%04h.", $realtime, w_addr, rdata);
                errors = errors + 1;
            end

            expected_mem[w_addr] = data;

            // Verify done deasserts on the following cycle
            @(posedge clk);
            @(negedge clk);
            if (done !== 1'b0) begin
                $display("[ERROR] %0t ns: done did not deassert after 1 cycle following write.", $realtime);
                errors = errors + 1;
            end
        end
    endtask

    // Task: Perform a synchronous read and check done/rdata
    task do_read(input [3:0] r_addr);
        begin
            @(negedge clk);
            start = 1'b1;
            write = 1'b0;
            addr  = r_addr;
            wdata = 16'hFFFF; // Dummy wdata to ensure it is ignored on read

            @(posedge clk); // DUT samples inputs here
            #0.01;
            @(negedge clk);
            // Deassert start after 1 cycle
            start = 1'b0;
            addr  = 4'h0;
            wdata = 16'h0000;

            if (done !== 1'b1) begin
                $display("[ERROR] %0t ns: Read from addr %0d failed to assert done.", $realtime, r_addr);
                errors = errors + 1;
            end
            if (rdata !== expected_mem[r_addr]) begin
                $display("[ERROR] %0t ns: Read mismatch at addr %0d! Expected 0x%04h, got 0x%04h.",
                         $realtime, r_addr, expected_mem[r_addr], rdata);
                errors = errors + 1;
            end

            // Verify done deasserts on the following cycle
            @(posedge clk);
            @(negedge clk);
            if (done !== 1'b0) begin
                $display("[ERROR] %0t ns: done did not deassert after 1 cycle following read.", $realtime);
                errors = errors + 1;
            end
        end
    endtask

    // Main test sequence
    initial begin
        $dumpfile("tb_reg_file.vcd");
        $dumpvars(0, tb_reg_file);

        errors = 0;
        $display("=== Starting Register File Self-Checking Testbench ===");

        // 1. Reset verification: ensure all 16 registers initialize to 0
        $display("[TEST 1] Reset initialization check...");
        apply_reset();
        for (i = 0; i < 16; i = i + 1) begin
            do_read(i[3:0]);
        end

        // 2. Write and read back unique values across all 16 registers
        $display("[TEST 2] Full address space write & read verification...");
        for (i = 0; i < 16; i = i + 1) begin
            do_write(i[3:0], 16'hA500 + i[15:0]);
        end
        for (i = 0; i < 16; i = i + 1) begin
            do_read(i[3:0]);
        end

        // 3. Overwrite verification
        $display("[TEST 3] Overwrite verification...");
        do_write(4'h5, 16'hDEAD);
        do_read(4'h5);
        do_write(4'h5, 16'hBEEF);
        do_read(4'h5);

        // 4. Idle / SLEEP retention check (start=0 for 10 wake-up cycles + extra)
        $display("[TEST 4] Idle / SLEEP state data retention check (15 cycles)...");
        repeat (15) @(posedge clk);
        for (i = 0; i < 16; i = i + 1) begin
            do_read(i[3:0]);
        end

        // 5. Mid-operation reset cancellation check
        $display("[TEST 5] Reset cancellation & clearing check...");
        @(negedge clk);
        start = 1'b1;
        write = 1'b1;
        addr  = 4'hA;
        wdata = 16'h1234;
        @(posedge clk); // Execute write and assert done
        #0.1;
        reset_n = 1'b0; // Assert async reset while done is high
        #0.1;
        if (done !== 1'b0 || rdata !== 16'h0000) begin
            $display("[ERROR] %0t ns: Async reset did not immediately clear done/rdata!", $realtime);
            errors = errors + 1;
        end
        apply_reset();
        for (i = 0; i < 16; i = i + 1) begin
            do_read(i[3:0]);
        end

        // 6. Randomized read/write stress test (100 operations)
        $display("[TEST 6] Randomized read/write sequence (100 ops)...");
        begin : rand_test
            integer seed;
            reg [3:0] r_a;
            reg [15:0] r_d;
            reg r_w;
            seed = 32'h2026_0216;
            for (i = 0; i < 100; i = i + 1) begin
                r_w = $random(seed) & 1'b1;
                r_a = $random(seed) & 4'hF;
                r_d = $random(seed) & 16'hFFFF;
                if (r_w)
                    do_write(r_a, r_d);
                else
                    do_read(r_a);
            end
        end

        // Summary
        if (errors == 0) begin
            $display("=== ALL TESTS PASSED WITH 0 ERRORS ===");
        end else begin
            $display("=== TESTBENCH FAILED WITH %0d ERROR(S) ===", errors);
        end

        $finish;
    end

endmodule
