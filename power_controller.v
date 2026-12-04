`timescale 1ps/1ps
`default_nettype none

module power_controller_optimized #(
    parameter integer WAKE_CYCLES = 10
) (
    input  wire       clk,
    input  wire       reset_n,
    input  wire [2:0] wake_req,
    input  wire [2:0] sleep_req,
    output wire [2:0] fu_active,
    output wire [2:0] fu_waking
);

    localparam [3:0] WAKE_COUNT = WAKE_CYCLES;

    localparam [1:0] SLEEP  = 2'b00,
                     WAKING = 2'b01,
                     ACTIVE = 2'b10;

    reg [1:0] state;
    reg [1:0] owner;
    reg [3:0] remaining;

    // Convert the selected FU number into a one-hot vector.
    wire [2:0] selected = 3'b001 << owner;

    wire valid_wake = (wake_req == 3'b001) ||
                      (wake_req == 3'b010) ||
                      (wake_req == 3'b100);

    assign fu_active =
        (reset_n && (state == ACTIVE)) ? selected : 3'b000;

    assign fu_waking =
        (reset_n && (state == WAKING)) ? selected : 3'b000;

    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            state     <= SLEEP;
            owner     <= 2'd0;
            remaining <= 4'd0;
        end else begin
            case (state)
                SLEEP: begin
                    // Accept one wake request unless its FU also
                    // receives a sleep request on this edge.
                    if (valid_wake &&
                        !(|(wake_req & sleep_req))) begin

                        case (wake_req)
                            3'b001: owner <= 2'd0; // ALU
                            3'b010: owner <= 2'd1; // ADD
                            3'b100: owner <= 2'd2; // REG
                            default: owner <= 2'd0;
                        endcase

                        state     <= WAKING;
                        remaining <= WAKE_COUNT;
                    end
                end

                WAKING: begin
                    if (sleep_req[owner]) begin
                        state     <= SLEEP;
                        remaining <= 4'd0;
                    end else if (remaining == 4'd1) begin
                        state     <= ACTIVE;
                        remaining <= 4'd0;
                    end else begin
                        remaining <= remaining - 4'd1;
                    end
                end

                ACTIVE: begin
                    if (sleep_req[owner])
                        state <= SLEEP;
                end

                default: begin
                    state     <= SLEEP;
                    owner     <= 2'd0;
                    remaining <= 4'd0;
                end
            endcase
        end
    end

endmodule

`default_nettype wire
