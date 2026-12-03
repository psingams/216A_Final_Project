`timescale 1ns/100ps

module test_fifo();

parameter WIDTH = 139;

reg clk;
reg reset;
reg push;
reg pop;

reg [WIDTH-1:0] data_in;
integer outfile;

wire [WIDTH-1:0] data_out;
wire             full;
wire             empty;

sync_fifo fifo(
    .clk (clk),
    .reset_n (reset),
    .push (push),
    .pop (pop),
    .data_in (data_in),
    .data_out (data_out),
    .full   (full),
    .empty  (empty)
);

integer seed=42;
initial clk = 1'b0;
always #4 clk = ~clk;

reg [WIDTH-1:0] rand1;
reg [WIDTH-1:0] rand2;
reg [WIDTH-1:0] rand3;

initial begin
    rand1 = {$random(seed),$random(seed),$random(seed),$random(seed),$random(seed)};
    rand2 = {$random(seed),$random(seed),$random(seed),$random(seed),$random(seed)};
    rand3 = {$random(seed),$random(seed),$random(seed),$random(seed),$random(seed)};
    outfile = $fopen("fifo_out.txt", "w");

    if (!outfile) begin
        $display("Cannot write output file!");
        $finish;
    end

    $fdisplay(outfile,"rand1=%b",rand1);
    $fdisplay(outfile,"rand2=%b",rand2);
    $fdisplay(outfile,"rand3=%b",rand3);

    // Synchronous active-low reset
    reset = 1'b0;
    push = 0;
    pop = 0;

    @(posedge clk);#1;

    if (data_out !== {WIDTH{1'b0}}) begin
        $fdisplay(outfile,
            "ERROR: Synchronous reset failed, data=%b",data_out);
    end

    //Feed rand1

    reset = 1'b1;
    push = 1'b1;
    data_in = rand1;

    @(posedge clk);#1;

    if (data_out !== rand1) begin
        $fdisplay(outfile,
            "ERROR: First load failed");
    end

    //Feed rand2

    reset = 1'b1;
    push = 1'b1;
    data_in = rand2;

    @(posedge clk);#1;

    if (data_out !== rand1) begin
        $fdisplay(outfile,
            "ERROR: Second load changed data_out");
    end

    //Feed rand3

    reset = 1'b1;
    push = 1'b1;
    data_in = rand3;

    @(posedge clk);#1;

    if (data_out !== rand1) begin
        $fdisplay(outfile,
            "ERROR: Third load changed data_out");
    end

    //Feed while full

    reset = 1'b1;
    push = 1'b1;
    data_in = rand2;

    @(posedge clk);#1;

    if (data_out !== rand1) begin
        $fdisplay(outfile,
            "ERROR: Full load changed data_out");
    end
    if (full !== 1'b1) begin
        $fdisplay(outfile,
            "ERROR: FIFO not full");
    end

    //pop and push while full

    reset = 1'b1;
    push = 1'b1;
    pop = 1'b1;
    data_in = rand2;

    @(posedge clk);#1;

    if (data_out !== rand2) begin
        $fdisplay(outfile,
            "ERROR: Pop failed");
    end
    if (full !== 1'b1) begin
        $fdisplay(outfile,
            "ERROR: FIFO not full");
    end

    //pop rand2

    reset = 1'b1;
    push = 1'b0;
    pop = 1'b1;
    data_in = rand2;

    @(posedge clk);#1;

    if (data_out !== rand3) begin
        $fdisplay(outfile,
            "ERROR: Pop rand2 failed");
    end

    $fclose(outfile);

    #10 $stop;

end

endmodule