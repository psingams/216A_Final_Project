`timescale 1ns / 1ps

module reg_file (
    input  wire        clk,
    input  wire        reset_n,
    input  wire        start,
    input  wire        write,
    input  wire [3:0]  addr,
    input  wire [15:0] wdata,
    output reg         done,
    output reg  [15:0] rdata
);

    // 16 x 16-bit register storage
    reg [15:0] mem [0:15];
    integer i;

    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            // Initialize all registers to zero on asynchronous active-low reset
            for (i = 0; i < 16; i = i + 1) begin
                mem[i] <= 16'h0000;
            end
            done  <= 1'b0;
            rdata <= 16'h0000;
        end else begin
            if (start) begin
                // One-cycle execution latency: assert done on next rising edge
                done <= 1'b1;
                if (write) begin
                    mem[addr] <= wdata;
                    rdata     <= 16'h0000; // Write responses return zero
                end else begin
                    rdata     <= mem[addr];
                end
            end else begin
                // Deassert done after 1 cycle; retain mem and rdata otherwise
                done <= 1'b0;
            end
        end
    end

endmodule
