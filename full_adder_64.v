`timescale 1ns / 1ps

module adder_64 (
    input  wire        clk,
    input  wire        reset_n,
    input  wire        start,
    input  wire [63:0] a,
    input  wire [63:0] b,
    input  wire        cin,
    output reg         done,
    output reg  [63:0] sum,
    output reg         cout
);

    // 64-bit Kogge-Stone parallel-prefix adder core (combinational)
    wire [63:0] p0, g0;
    wire [63:0] p1, g1;
    wire [63:0] p2, g2;
    wire [63:0] p3, g3;
    wire [63:0] p4, g4;
    wire [63:0] p5, g5;
    wire [63:0] p6, g6;
    wire [64:0] c;
    wire [63:0] comb_sum;
    wire        comb_cout;

    // Input gating registers to prevent switching activity during SLEEP/WAKING
    reg  [63:0] a_reg, b_reg;
    reg         cin_reg;
    reg         busy;

    genvar i;

    // Stage 0: Bitwise Propagate & Generate
    assign p0 = a_reg ^ b_reg;
    assign g0 = a_reg & b_reg;

    // Stage 1: Distance 1
    generate
        for (i = 0; i < 64; i = i + 1) begin : ks_stage1
            if (i < 1) begin
                assign g1[i] = g0[i];
                assign p1[i] = p0[i];
            end else begin
                assign g1[i] = g0[i] | (p0[i] & g0[i-1]);
                assign p1[i] = p0[i] & p0[i-1];
            end
        end
    endgenerate

    // Stage 2: Distance 2
    generate
        for (i = 0; i < 64; i = i + 1) begin : ks_stage2
            if (i < 2) begin
                assign g2[i] = g1[i];
                assign p2[i] = p1[i];
            end else begin
                assign g2[i] = g1[i] | (p1[i] & g1[i-2]);
                assign p2[i] = p1[i] & p1[i-2];
            end
        end
    endgenerate

    // Stage 3: Distance 4
    generate
        for (i = 0; i < 64; i = i + 1) begin : ks_stage3
            if (i < 4) begin
                assign g3[i] = g2[i];
                assign p3[i] = p2[i];
            end else begin
                assign g3[i] = g2[i] | (p2[i] & g2[i-4]);
                assign p3[i] = p2[i] & p2[i-4];
            end
        end
    endgenerate

    // Stage 4: Distance 8
    generate
        for (i = 0; i < 64; i = i + 1) begin : ks_stage4
            if (i < 8) begin
                assign g4[i] = g3[i];
                assign p4[i] = p3[i];
            end else begin
                assign g4[i] = g3[i] | (p3[i] & g3[i-8]);
                assign p4[i] = p3[i] & p3[i-8];
            end
        end
    endgenerate

    // Stage 5: Distance 16
    generate
        for (i = 0; i < 64; i = i + 1) begin : ks_stage5
            if (i < 16) begin
                assign g5[i] = g4[i];
                assign p5[i] = p4[i];
            end else begin
                assign g5[i] = g4[i] | (p4[i] & g4[i-16]);
                assign p5[i] = p4[i] & p4[i-16];
            end
        end
    endgenerate

    // Stage 6: Distance 32
    generate
        for (i = 0; i < 64; i = i + 1) begin : ks_stage6
            if (i < 32) begin
                assign g6[i] = g5[i];
                assign p6[i] = p5[i];
            end else begin
                assign g6[i] = g5[i] | (p5[i] & g5[i-32]);
                assign p6[i] = p5[i] & p5[i-32];
            end
        end
    endgenerate

    // Carry computation incorporating cin
    assign c[0] = cin_reg;
    generate
        for (i = 0; i < 64; i = i + 1) begin : ks_carry
            assign c[i+1] = g6[i] | (p6[i] & cin_reg);
        end
    endgenerate

    // Final Sum and Carry-out
    assign comb_sum  = p0 ^ c[63:0];
    assign comb_cout = c[64];

    // Sequential wrapper (2-cycle execution latency: Cycle 1 capture inputs, Cycle 2 register output & assert done)
    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            a_reg   <= 64'd0;
            b_reg   <= 64'd0;
            cin_reg <= 1'b0;
            busy    <= 1'b0;
            done    <= 1'b0;
            sum     <= 64'd0;
            cout    <= 1'b0;
        end else begin
            if (start) begin
                a_reg   <= a;
                b_reg   <= b;
                cin_reg <= cin;
                busy    <= 1'b1;
                done    <= 1'b0;
            end else if (busy) begin
                sum     <= comb_sum;
                cout    <= comb_cout;
                done    <= 1'b1;
                busy    <= 1'b0;
            end else begin
                done    <= 1'b0;
            end
        end
    end

endmodule
