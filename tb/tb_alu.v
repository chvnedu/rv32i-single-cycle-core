`timescale 1ns/1ps

module tb_alu ();
reg [2:0] alu_control;
reg [31:0] a;
reg [31:0] b;
wire [31:0] result;

alu test1(alu_control,a,b,result);
task check_alu;
        input [2:0] operation;
        input [31:0] operand_a;
        input [31:0] operand_b;
        input [31:0] expected;

        begin
            alu_control = operation;
            a = operand_a;
            b = operand_b;
            #1; 
            if(result !== expected) begin
                $fatal("Operation %b Failed, Expected %h, got %h", operation, expected, result);
            end else begin
                $display("Operation %b Passed", operation);
            end
        end
    endtask

initial begin
    check_alu(3'b000, 32'd7, 32'd9, 32'd16); //ADD
    #5 check_alu(3'b001, 32'd7, 32'd9, 32'hfffffffe); //SUB
    #5 check_alu(3'b010, 32'd7, 32'd9, 32'd1); //AND
    #5 check_alu(3'b011, 32'd7, 32'd9, 32'd15); //OR
    #5 check_alu(3'b100, 32'd7, 32'd9, 32'd14); //XOR

    //32-bit boundaries and wraparound
    #5 check_alu(3'b000, 32'hffffffff, 32'd1, 32'd0);
    #5 check_alu(3'b001, 32'd0, 32'd1, 32'hffffffff);
    //Unsupported ALU control
    #5 check_alu(3'b111, 32'd0, 32'd1, 32'd0);

    $display("ALL ALU TESTS PASSED");
    $finish;
end

initial begin
    #500;
    $fatal(1, "TIMEOUT: ALU testbench did not finish");
end
endmodule
