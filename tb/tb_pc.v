`timescale 1ns/1ps

module tb_pc();
reg clk;
reg reset;
wire [31:0] pc_out;
integer errors = 0;
pc dut(.clk(clk), .reset(reset), .pc_out(pc_out));

task check_pc;
        input [31:0] pc_addr;
        input [31:0] expected;

        begin
            if (pc_addr !== expected) begin
                $error("Expected PC = %d got %d", expected, pc_addr);
                errors += 1;
            end
        end
    endtask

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
    check_pc(pc_out,32'd0);

    reset = 1'b0;

    // Check PC increments
    @(posedge clk);
    #1;
    check_pc(pc_out,32'd4);

    @(posedge clk);
    #1;
    check_pc(pc_out,32'd8);

    @(posedge clk);
    #1;
    check_pc(pc_out,32'd12);

    @(posedge clk);
    #1;
    check_pc(pc_out,32'd16);

    // Reset after increments
    @(negedge clk);
    reset = 1'b1;

    @(posedge clk);
    #1;
    check_pc(pc_out, 32'd0);

    // Release reset and verify increment resumes
    reset = 1'b0;

    @(posedge clk);
    #1;
    check_pc(pc_out,32'd4);

    if(errors == 0) begin
        $display("ALL PC TESTS PASSED");
    end else begin
        $fatal(1,"%0d TESTS FAILED", errors);
    end

    $finish;
end

// Simulation timeout
initial begin
    #500;
    $fatal(1, "TIMEOUT: PC Testbench did not complete");
end

endmodule
