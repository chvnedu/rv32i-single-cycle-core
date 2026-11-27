`timescale 1ns/1ps

module tb_control_unit();
    reg [6:0] opcode;
    reg [2:0] funct3;
    reg [6:0] funct7;

    wire [2:0] alu_control;
    wire alu_src;
    wire reg_write;

control_unit dut (
    .opcode(opcode),
    .funct3(funct3),
    .funct7(funct7),
    .alu_control(alu_control),
    .alu_src(alu_src),
    .reg_write(reg_write)
);

task check_control;

    input [6:0] opC;
    input [2:0] f3;
    input [6:0] f7;
    input [4:0] expected;

    begin
        opcode = opC;
        funct3 = f3;
        funct7 = f7;
        #1;

        if ({alu_control, alu_src, reg_write} !== expected) begin
            $fatal(1, "Control failed: got %b, expected %b", {alu_control, alu_src, reg_write}, expected);
        end
    end
endtask

initial begin
    // ADD
    check_control(7'b0110011, 3'b000, 7'b0000000, 5'b000_0_1);

    // SUB
    check_control(7'b0110011, 3'b000, 7'b0100000, 5'b001_0_1);

    // AND
    check_control(7'b0110011, 3'b111, 7'b0000000, 5'b010_0_1);

    // OR
    check_control(7'b0110011, 3'b110, 7'b0000000, 5'b011_0_1);

    // XOR
    check_control(7'b0110011, 3'b100, 7'b0000000, 5'b100_0_1);

    // ADDI (positive immediate)
    check_control(7'b0010011, 3'b000, 7'b0000000, 5'b000_1_1);

    // ADDI (negative immediate, funct7 bits are ignored)
    check_control(7'b0010011, 3'b000, 7'b1111111, 5'b000_1_1);

    // Invalid R-type funct7
    check_control(7'b0110011, 3'b000, 7'b1111111, 5'b000_0_0);

    // Invalid XOR funct7
    check_control(7'b0110011, 3'b100, 7'b0100000, 5'b000_0_0);

    // Unsupported opcode
    check_control(7'b1111111, 3'b000, 7'b0000000, 5'b000_0_0);

    $display("ALL CONTROL UNIT TESTS PASSED");
    $finish;
end

initial begin
    #500;
    $fatal(1, "TIMEOUT: Control Unit Testbench did not complete");
end

endmodule
