`timescale 1ns/1ps

module tb_alu ();
reg [3:0] alu_control;
reg [31:0] a;
reg [31:0] b;
wire [31:0] result;
integer errors = 0;
`include "alu_defs.vh"

alu dut(alu_control,a,b,result);
task check_alu;
        input [3:0] operation;
        input [31:0] operand_a;
        input [31:0] operand_b;
        input [31:0] expected;

        begin
            alu_control = operation;
            a = operand_a;
            b = operand_b;
            #1;
            if(result !== expected) begin
                $error("Operation %b Failed, Expected %h, got %h", operation, expected, result);
                errors += 1;
            end
        end
    endtask

initial begin
    check_alu(ALU_ADD, 32'd7, 32'd9, 32'd16);
    #5 check_alu(ALU_ADD, 32'hffffffff, 32'd1, 32'd0);

    #5 check_alu(ALU_SUB, 32'd7, 32'd9, 32'hfffffffe);
    #5 check_alu(ALU_SUB, 32'd0, 32'd1, 32'hffffffff);

    #5 check_alu(ALU_AND, 32'd7, 32'd9, 32'd1);
    #5 check_alu(ALU_OR, 32'd7, 32'd9, 32'd15);
    #5 check_alu(ALU_XOR, 32'd7, 32'd9, 32'd14);

    #5 check_alu(ALU_SLL, 32'd3, 32'd3, 32'd24);
    #5 check_alu(ALU_SLL, 32'd1, 32'd31, 32'h80000000);
    #5 check_alu(ALU_SLL, 32'd3, 32'd35, 32'd24);

    #5 check_alu(ALU_SLT, 32'd1, 32'd100, 32'd1);
    #5 check_alu(ALU_SLT, 32'd3, 32'd3, 32'd0);
    #5 check_alu(ALU_SLT, 32'hffffffff, 32'd1, 32'd1);

    #5 check_alu(ALU_SLTU, 32'd1, 32'd100, 32'd1);
    #5 check_alu(ALU_SLTU, 32'd3, 32'd3, 32'd0);
    #5 check_alu(ALU_SLTU, 32'hffffffff, 32'd1, 32'd0);

    #5 check_alu(ALU_SRL, 32'd48, 32'd3, 32'd6);
    #5 check_alu(ALU_SRL, 32'h80000000, 32'd31, 32'd1);
    #5 check_alu(ALU_SRL, 32'd48, 32'd35, 32'd6);

    #5 check_alu(ALU_SRA, 32'd48, 32'd4, 32'd3);
    #5 check_alu(ALU_SRA, 32'hfffffff7, 32'd31, 32'hffffffff);
    #5 check_alu(ALU_SRA, 32'h80000000, 32'd36, 32'hf8000000);

    #5 check_alu(4'b1010, 32'd10, 32'd9, 32'd0);

    if(errors == 0)
    $display("ALL ALU TESTS PASSED");
    else
    $fatal(1,"%0d ALU TEST(S) FAILED", errors);
    $finish;
end

initial begin
    #500;
    $fatal(1, "TIMEOUT: ALU Testbench did not complete");
end
endmodule
