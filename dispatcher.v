module dispatcher (
    input  wire         clk,
    input  wire         reset_n,

    // FIFO Interface
    input  wire         fifo_empty,
    input  wire [138:0] fifo_head,
    output reg          fifo_pop,

    // Power Controller Interface (Bit 0: ALU, Bit 1: ADD, Bit 2: REG)
    output reg  [2:0]   wake_req,
    output reg  [2:0]   sleep_req,
    input  wire [2:0]   fu_active,

    // Functional Unit Start & Done Handshakes
    output reg  [2:0]   fu_start,
    input  wire [2:0]   fu_done,

    // Shared / Routed Operands to Functional Units
    output wire [63:0]  add_a,
    output wire [63:0]  add_b,
    output wire         add_cin,

    output wire [7:0]   alu_a,
    output wire [7:0]   alu_b,
    output wire [2:0]   alu_opcode,

    output wire         reg_write,
    output wire [3:0]   reg_addr,
    output wire [15:0]  reg_wdata,

    // Control to Response Selector & Top-Level Valid
    output reg  [1:0]   resp_unit,
    output reg          resp_capture, // Pulses when FU done is sampled
    output reg          resp_valid
);

    // -------------------------------------------------------------------------
    // State Encoding
    // -------------------------------------------------------------------------
    localparam [1:0] S_IDLE    = 2'b00,
                     S_WAKE    = 2'b01,
                     S_EXECUTE = 2'b10,
                     S_RESPOND = 2'b11;

    reg [1:0] state, next_state;

    // -------------------------------------------------------------------------
    // Latched Current Request Registers
    // -------------------------------------------------------------------------
    reg [1:0]  cur_unit;
    reg [2:0]  cur_opcode;
    reg [63:0] cur_a;
    reg [63:0] cur_b;
    reg [3:0]  cur_addr;
    reg        cur_cin;
    reg        cur_write;

    // Unpack FIFO head wires (Matches spec: {unit, opcode, a, b, addr, cin, write})
    wire [1:0]  head_unit   = fifo_head[138:137];
    wire [2:0]  head_opcode = fifo_head[136:134];
    wire [63:0] head_a      = fifo_head[133:70];
    wire [63:0] head_b      = fifo_head[69:6];
    wire [3:0]  head_addr   = fifo_head[5:2];
    wire        head_cin    = fifo_head[1];
    wire        head_write  = fifo_head[0];

    // -------------------------------------------------------------------------
    // One-Hot Decoding for Unit Selection
    // -------------------------------------------------------------------------
    // Unit encoding: ALU = 2'b00, ADD = 2'b01, REG = 2'b10
    reg [2:0] head_unit_onehot;
    reg [2:0] cur_unit_onehot;

    always @(*) begin
        case (head_unit)
            2'b00:   head_unit_onehot = 3'b001; // ALU
            2'b01:   head_unit_onehot = 3'b010; // ADD
            2'b10:   head_unit_onehot = 3'b100; // REG
            default: head_unit_onehot = 3'b000;
        endcase

        case (cur_unit)
            2'b00:   cur_unit_onehot = 3'b001; // ALU
            2'b01:   cur_unit_onehot = 3'b010; // ADD
            2'b10:   cur_unit_onehot = 3'b100; // REG
            default: cur_unit_onehot = 3'b000;
        endcase
    end

    // Status of the currently selected FU
    wire selected_fu_active = |(cur_unit_onehot & fu_active);
    wire selected_fu_done   = |(cur_unit_onehot & fu_done);

    // -------------------------------------------------------------------------
    // Operand Assignments to Functional Units
    // -------------------------------------------------------------------------
    assign add_a      = cur_a;
    assign add_b      = cur_b;
    assign add_cin    = cur_cin;

    assign alu_a      = cur_a[7:0];
    assign alu_b      = cur_b[7:0];
    assign alu_opcode = cur_opcode;

    assign reg_write  = cur_write;
    assign reg_addr   = cur_addr;
    assign reg_wdata  = cur_a[15:0];

    // -------------------------------------------------------------------------
    // Sequential State & Request Latching
    // -------------------------------------------------------------------------
    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            state      <= S_IDLE;
            cur_unit   <= 2'b00;
            cur_opcode <= 3'b000;
            cur_a      <= 64'd0;
            cur_b      <= 64'd0;
            cur_addr   <= 4'd0;
            cur_cin    <= 1'b0;
            cur_write  <= 1'b0;
            resp_unit  <= 2'b00;
        end else begin
            state <= next_state;

            // Latch request from FIFO head when popping in IDLE
            if (state == S_IDLE && !fifo_empty) begin
                cur_unit   <= head_unit;
                cur_opcode <= head_opcode;
                cur_a      <= head_a;
                cur_b      <= head_b;
                cur_addr   <= head_addr;
                cur_cin    <= head_cin;
                cur_write  <= head_write;
                resp_unit  <= head_unit;
            end
        end
    end

    // -------------------------------------------------------------------------
    // Combinational Next-State & Control Signal Logic
    // -------------------------------------------------------------------------
    always @(*) begin
        // Default outputs (deasserted)
        next_state   = state;
        fifo_pop     = 1'b0;
        wake_req     = 3'b000;
        sleep_req    = 3'b000;
        fu_start     = 3'b000;
        resp_capture = 1'b0;
        resp_valid   = 1'b0;

        case (state)
            S_IDLE: begin
                if (!fifo_empty) begin
                    fifo_pop   = 1'b1;
                    wake_req   = head_unit_onehot; // 1-cycle pulse to start wake-up
                    next_state = S_WAKE;
                end
            end

            S_WAKE: begin
                // Wait for the 10-cycle wake-up interval to complete
                if (selected_fu_active) begin
                    fu_start   = cur_unit_onehot; // 1-cycle start pulse
                    next_state = S_EXECUTE;
                end
            end

            S_EXECUTE: begin
                // Wait for the selected FU to finish execution
                if (selected_fu_done) begin
                    resp_capture = 1'b1;            // Tell response selector to latch result
                    sleep_req    = cur_unit_onehot; // Return FU to SLEEP state
                    next_state   = S_RESPOND;
                end
            end

            S_RESPOND: begin
                resp_valid = 1'b1;                  // 1-cycle external response valid
                next_state = S_IDLE;
            end

            default: begin
                next_state = S_IDLE;
            end
        endcase
    end

endmodule