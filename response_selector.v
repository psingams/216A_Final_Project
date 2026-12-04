module response_selector (
    input  wire        clk,
    input  wire        reset_n,

    // Control from Dispatcher
    input  wire [1:0]  sel_unit,     // ALU=00, ADD=01, REG=10
    input  wire        reg_was_write,
    input  wire        resp_capture, // Latches selected result on FU completion

    // Functional Unit Results
    input  wire [63:0] add_sum,
    input  wire        add_cout,
    input  wire [15:0] alu_result,
    input  wire [15:0] reg_rdata,

    // Registered Output to External Response Interface
    output reg  [64:0] resp_data
);

    reg [64:0] formatted_result;

    // -------------------------------------------------------------------------
    // Combinational Result Formatting & Multiplexing
    // -------------------------------------------------------------------------
    always @(*) begin
        case (sel_unit)
            2'b00: begin
                // ALU: 16-bit result zero-extended to 65 bits
                formatted_result = {49'd0, alu_result};
            end

            2'b01: begin
                // Adder: {Cout, Sum[63:0]}
                formatted_result = {add_cout, add_sum};
            end

            2'b10: begin
                // REG: 0 for writes, 16-bit rdata zero-extended for reads
                if (reg_was_write)
                    formatted_result = 65'd0;
                else
                    formatted_result = {49'd0, reg_rdata};
            end

            default: begin
                formatted_result = 65'd0;
            end
        endcase
    end

    // -------------------------------------------------------------------------
    // Output Register (Holds data valid during S_RESPOND)
    // -------------------------------------------------------------------------
    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            resp_data <= 65'd0;
        end else if (resp_capture) begin
            resp_data <= formatted_result;
        end
    end

endmodule