`timescale 1ps/1ps
`default_nettype none

////////////////////////////////////////////////////////////////////////////////
// Module: Project_Top
// Description:
//   Top-level digital processing system integrating:
//     - 3-entry x 139-bit synchronous request FIFO (sync_fifo)
//     - Request dispatcher / arbiter (dispatcher)
//     - Per-FU wake/sleep power controller with 10-cycle wake latency
//       (power_controller)
//     - 8-bit registered ALU wrapped with start/done protocol (alu_wrapper -> Lab2_ALU)
//     - 64-bit adder with start/done protocol (adder_64). The architecture is
//       chosen at compile time by the adder file: full_adder_64_unopt.v
//       (baseline, behavioral +) or full_adder_64.v (optimized, Kogge-Stone)
//     - 16 x 16-bit register file (reg_file)
//     - Output formatting & response capture logic (response_selector)
////////////////////////////////////////////////////////////////////////////////

module Project_Top (
    input  wire        clk, reset_n,
    input  wire        req_valid,
    output wire        req_ready,
    input  wire [1:0]  req_unit,
    input  wire [2:0]  req_opcode,
    input  wire [63:0] req_a, req_b,
    input  wire [3:0]  req_addr,
    input  wire        req_cin, req_write,
    output wire        resp_valid,
    output wire [64:0] resp_data,
    output wire [1:0]  resp_unit
);

    // -------------------------------------------------------------------------
    // FIFO Interconnect
    // -------------------------------------------------------------------------
    // Packing matches dispatcher & spec:
    //   {req_unit[1:0], req_opcode[2:0], req_a[63:0], req_b[63:0],
    //    req_addr[3:0], req_cin, req_write} = 139 bits
    wire [138:0] fifo_data_in;
    wire [138:0] fifo_head;
    wire         fifo_push;
    wire         fifo_pop;
    wire         fifo_full;
    wire         fifo_empty;

    assign fifo_data_in = {req_unit, req_opcode, req_a, req_b, req_addr, req_cin, req_write};
    assign req_ready    = reset_n & (~fifo_full | fifo_pop);
    assign fifo_push    = req_valid & req_ready;

    sync_fifo #(
        .DEPTH (3),
        .WIDTH (139)
    ) u_fifo (
        .clk      (clk),
        .reset_n  (reset_n),
        .push     (fifo_push),
        .pop      (fifo_pop),
        .data_in  (fifo_data_in),
        .data_out (fifo_head),
        .full     (fifo_full),
        .empty    (fifo_empty)
    );

    // -------------------------------------------------------------------------
    // Power Controller & Dispatcher Control Interconnect
    // -------------------------------------------------------------------------
    // Bit mapping: [0] = ALU, [1] = ADD, [2] = REG
    wire [2:0]  wake_req;
    wire [2:0]  sleep_req;
    wire [2:0]  fu_active;
    wire [2:0]  fu_waking;
    wire [2:0]  fu_start;
    wire [2:0]  fu_done;

    // Shared / routed FU operand buses
    wire [63:0] add_a;
    wire [63:0] add_b;
    wire        add_cin;

    wire [7:0]  alu_a;
    wire [7:0]  alu_b;
    wire [2:0]  alu_opcode;

    wire        reg_write;
    wire [3:0]  reg_addr;
    wire [15:0] reg_wdata;

    // Functional unit outputs
    wire        alu_done;
    wire [15:0] alu_result;

    wire        add_done;
    wire [63:0] add_sum;
    wire        add_cout;

    wire        reg_done;
    wire [15:0] reg_rdata;

    wire        resp_capture;

    assign fu_done = {reg_done, add_done, alu_done};

    dispatcher u_dispatcher (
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

    power_controller #(
        .WAKE_CYCLES (10)
    ) u_power_ctrl (
        .clk       (clk),
        .reset_n   (reset_n),
        .wake_req  (wake_req),
        .sleep_req (sleep_req),
        .fu_active (fu_active),
        .fu_waking (fu_waking)
    );

    // -------------------------------------------------------------------------
    // Functional Units
    // -------------------------------------------------------------------------
    alu_wrapper u_alu (
        .clk     (clk),
        .reset_n (reset_n),
        .start   (fu_start[0]),
        .a       (alu_a),
        .b       (alu_b),
        .opcode  (alu_opcode),
        .done    (alu_done),
        .result  (alu_result)
    );

    adder_64 u_adder (
        .clk     (clk),
        .reset_n (reset_n),
        .start   (fu_start[1]),
        .a       (add_a),
        .b       (add_b),
        .cin     (add_cin),
        .done    (add_done),
        .sum     (add_sum),
        .cout    (add_cout)
    );

    reg_file u_reg_file (
        .clk     (clk),
        .reset_n (reset_n),
        .start   (fu_start[2]),
        .write   (reg_write),
        .addr    (reg_addr),
        .wdata   (reg_wdata),
        .done    (reg_done),
        .rdata   (reg_rdata)
    );

    // -------------------------------------------------------------------------
    // Response Selector
    // -------------------------------------------------------------------------
    response_selector u_resp_selector (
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

endmodule


////////////////////////////////////////////////////////////////////////////////
// Module: alu_wrapper
// Description:
//   Sequential start/done wrapper around Lab2_ALU.
//   Gates operands to quiescent idle values (0, 0, 3'b111) whenever inactive
//   to prevent unnecessary switching activity during SLEEP and WAKING.
//   Execution latency: 2 clock cycles (start sampled -> operands latched in
//   Lab2_ALU -> registered result & done asserted on next rising clock edge).
////////////////////////////////////////////////////////////////////////////////

module alu_wrapper (
    input  wire        clk,
    input  wire        reset_n,
    input  wire        start,
    input  wire [7:0]  a,
    input  wire [7:0]  b,
    input  wire [2:0]  opcode,
    output reg         done,
    output wire [15:0] result
);

    reg busy;

    wire       accept_start = start & ~busy;
    wire [7:0] gated_a      = accept_start ? a      : 8'd0;
    wire [7:0] gated_b      = accept_start ? b      : 8'd0;
    wire [2:0] gated_opcode = accept_start ? opcode : 3'b111;

    Lab2_ALU u_lab2_alu (
        .clk_p_i   (clk),
        .reset_n_i (reset_n),
        .data_a_i  (gated_a),
        .data_b_i  (gated_b),
        .inst_i    (gated_opcode),
        .data_o    (result)
    );

    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            busy <= 1'b0;
            done <= 1'b0;
        end else begin
            if (accept_start) begin
                busy <= 1'b1;
                done <= 1'b0;
            end else if (busy) begin
                busy <= 1'b0;
                done <= 1'b1;
            end else begin
                done <= 1'b0;
            end
        end
    end

endmodule

`default_nettype wire
