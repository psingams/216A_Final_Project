// Parameterized synchronous FIFO (first-word fall-through)
//  - Oldest entry is visible on data_out whenever the FIFO is nonempty.
//  - pop removes the oldest entry on the rising clock edge.
//  - push is accepted when not full, or when a valid pop occurs on the same edge.
//  - A pop while empty is ignored (internally masked).
//  - Asynchronous active-low reset (reset_n) clears pointers and count, so all
//    pending requests are discarded. Storage is not reset: data_out is forced to
//    zero while empty, and a slot is only read after it has been written.

module sync_fifo #(
    parameter DEPTH = 3,
    parameter WIDTH = 139
) (
    input  wire             clk,
    input  wire             reset_n,
    input  wire             push,
    input  wire             pop,
    input  wire [WIDTH-1:0] data_in,
    output wire [WIDTH-1:0] data_out,
    output wire             full,
    output wire             empty
);

    localparam PTR_W = (DEPTH > 1) ? $clog2(DEPTH)     : 1;
    localparam CNT_W = $clog2(DEPTH + 1);

    // Raw storage: DEPTH * WIDTH bits (3 * 139 = 417 by default)
    reg [WIDTH-1:0] mem [0:DEPTH-1];

    reg [PTR_W-1:0] rd_ptr;
    reg [PTR_W-1:0] wr_ptr;
    reg [CNT_W-1:0] count;

    assign empty = (count == 0);
    assign full  = (count == DEPTH);

    // Never pop an empty FIFO; allow push when not full or on a simultaneous valid pop
    wire do_pop  = pop  & ~empty;
    wire do_push = push & (~full | do_pop);

    // Oldest entry visible whenever nonempty (zero when empty to avoid X propagation)
    assign data_out = empty ? {WIDTH{1'b0}} : mem[rd_ptr];

    // Pointer increment with wraparound (DEPTH need not be a power of two)
    function [PTR_W-1:0] next_ptr(input [PTR_W-1:0] p);
        begin
            next_ptr = (p == DEPTH-1) ? {PTR_W{1'b0}} : p + 1'b1;
        end
    endfunction

    // Storage: written only on an accepted push. No reset is needed (see above),
    // so these flops stay plain enable flops.
    always @(posedge clk) begin
        if (do_push)
            mem[wr_ptr] <= data_in;
    end

    // Control state: asynchronous active-low reset, matching the spec's reset_n.
    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            rd_ptr <= {PTR_W{1'b0}};
            wr_ptr <= {PTR_W{1'b0}};
            count  <= {CNT_W{1'b0}};
        end else begin
            if (do_push)
                wr_ptr <= next_ptr(wr_ptr);

            if (do_pop)
                rd_ptr <= next_ptr(rd_ptr);

            case ({do_push, do_pop})
                2'b10:   count <= count + 1'b1;
                2'b01:   count <= count - 1'b1;
                default: count <= count;   // idle, or push+pop together
            endcase
        end
    end

endmodule