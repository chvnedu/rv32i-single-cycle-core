`timescale 1ns/1ps

module tb_pc();
reg clk;
reg reset;
wire [31:0] pc_out;
pc test1(.clk(clk), .reset(reset), .pc_out(pc_out));

initial begin
    clk = 1'b0;
    forever begin
        #5 clk = ~clk;
    end
end

initial begin
    // Initial reset
    reset = 1'b1;

    @(posedge clk);
    #1;
    if (pc_out !== 32'd0)
        $error("Reset failed: Expected 0, got %d", pc_out);

    reset = 1'b0;

    // Check PC increments
    @(posedge clk);
    #1;
    if (pc_out !== 32'd4)
        $error("Expected PC = 4, got %d", pc_out);

    @(posedge clk);
    #1;
    if (pc_out !== 32'd8)
        $error("Expected PC = 8, got %d", pc_out);

    @(posedge clk);
    #1;
    if (pc_out !== 32'd12)
        $error("Expected PC = 12, got %d", pc_out);

    @(posedge clk);
    #1;
    if (pc_out !== 32'd16)
        $error("Expected PC = 16, got %d", pc_out);

    // Reset after increments
    @(negedge clk);
    reset = 1'b1;

    @(posedge clk);
    #1;
    if (pc_out !== 32'd0)
        $error("Second reset failed: Expected 0, got %d", pc_out);

    // Release reset and verify increment resumes
    reset = 1'b0;

    @(posedge clk);
    #1;
    if (pc_out !== 32'd4)
        $error("Expected PC = 4 after reset, got %d", pc_out);

    $display("ALL PC TESTS PASSED");
    $finish;
end

// Simulation timeout
initial begin
    #500;
    $fatal(1, "TIMEOUT: PC testbench did not finish");
end

endmodule
