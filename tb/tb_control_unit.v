`timescale 1ns/1ps

module tb_control_unit();
    reg [6:0] opcode;
    reg [2:0] funct3;
    reg [6:0] funct7;

    wire [3:0] alu_control;
    wire alu_src;
    wire reg_write;
    integer errors = 0;

`include "alu_defs.vh"
localparam OP_REG = 7'b0110011, OP_IMM = 7'b0010011;
localparam REG_SRC_WR = 2'b0_1, IMM_SRC_WR = 2'b1_1, IMM_SRC_NO_WR = 2'b1_0, DEF_SRC_WR = 2'b0_0;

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
    input [9:0] funct_fields;
    input [5:0] expected;

    begin
        opcode = opC;
        {funct7, funct3} = funct_fields;
        #1;

        if ({alu_control, alu_src, reg_write} !== expected) begin
            $error("Control failed: got %0b, expected %0b", {alu_control, alu_src, reg_write}, expected);
            errors += 1;
        end
    end
endtask

initial begin

    check_control(OP_REG, 10'b0000000_000, {ALU_ADD, REG_SRC_WR});
    check_control(OP_REG, 10'b0100000_000, {ALU_SUB, REG_SRC_WR});
    check_control(OP_REG, 10'b0000000_111, {ALU_AND, REG_SRC_WR});
    check_control(OP_REG, 10'b0000000_110, {ALU_OR, REG_SRC_WR});
    check_control(OP_REG, 10'b0000000_100, {ALU_XOR, REG_SRC_WR});

    check_control(OP_IMM, 10'b0000000_000, {ALU_ADD, IMM_SRC_WR});
    check_control(OP_IMM, 10'b0000000_100, {ALU_XOR, IMM_SRC_WR});
    check_control(OP_IMM, 10'b0000000_110, {ALU_OR, IMM_SRC_WR});
    check_control(OP_IMM, 10'b0000000_111, {ALU_AND, IMM_SRC_WR});

    check_control(OP_IMM, 10'b1111111_000, {ALU_ADD, IMM_SRC_WR});
    check_control(OP_REG, 10'b1111111_000, {ALU_ADD, DEF_SRC_WR}); //invalid funct7

    check_control(7'b1111111, 10'b0000000_000, {ALU_ADD, DEF_SRC_WR}); //invalid opcode

    check_control(OP_REG, 10'b0000000_001, {ALU_SLL, REG_SRC_WR});
    check_control(OP_REG, 10'b0000000_010, {ALU_SLT, REG_SRC_WR});
    check_control(OP_REG, 10'b0000000_011, {ALU_SLTU, REG_SRC_WR});
    check_control(OP_REG, 10'b0000000_101, {ALU_SRL, REG_SRC_WR});
    check_control(OP_REG, 10'b0100000_101, {ALU_SRA, REG_SRC_WR});

    check_control(OP_IMM, 10'b0000000_010, {ALU_SLT, IMM_SRC_WR});
    check_control(OP_IMM, 10'b0000000_011, {ALU_SLTU, IMM_SRC_WR});
    check_control(OP_IMM, 10'b0000000_001, {ALU_SLL, IMM_SRC_WR});
    check_control(OP_IMM, 10'b0000000_101, {ALU_SRL, IMM_SRC_WR});
    check_control(OP_IMM, 10'b0100000_101, {ALU_SRA, IMM_SRC_WR});

    check_control(OP_IMM, 10'b0100000_001, {ALU_ADD, IMM_SRC_NO_WR});
    check_control(OP_IMM, 10'b1000000_101, {ALU_ADD, IMM_SRC_NO_WR});

    if(errors == 0) begin
        $display("ALL CONTROL UNIT TESTS PASSED");
    end else begin
        $fatal(1, "%0d CONTROL UNIT TEST(S) FAILED", errors);
    end
    $finish;
end

initial begin
    #500;
    $fatal(1, "TIMEOUT: Control Unit Testbench did not complete");
end

endmodule
