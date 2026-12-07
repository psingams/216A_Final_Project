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

    reg [63:0] a_reg, b_reg;
    reg        cin_reg;
    reg        busy;

    wire [64:0] result;

    assign result = {1'b0, a_reg} +
                    {1'b0, b_reg} +
                    cin_reg;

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
                {cout, sum} <= result;
                done       <= 1'b1;
                busy       <= 1'b0;
            end else begin
                done <= 1'b0;
            end
        end
    end

endmodule
