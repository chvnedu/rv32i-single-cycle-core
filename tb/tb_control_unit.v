`timescale 1ns/1ps

module tb_control_unit();
    reg [6:0] opcode;
    reg [2:0] funct3;
    reg [6:0] funct7;

    wire [3:0] alu_control;
    wire [1:0] alu_src;
    wire reg_write;
    wire wb_sel;
    integer errors = 0;

`include "alu_defs.vh"
`include "control_defs.vh"

control_unit dut (
    .opcode(opcode),
    .funct3(funct3),
    .funct7(funct7),
    .alu_control(alu_control),
    .alu_src(alu_src),
    .reg_write(reg_write),
    .wb_sel(wb_sel)
);
localparam WRITE_ALU = 2'b1_0, WRITE_IMM = 2'b1_1, WRITE_NONE = 2'b0_0;
task check_control;

    input [6:0] opC;
    input [9:0] funct_fields;
    input [7:0] expected;

    begin
        opcode = opC;
        {funct7, funct3} = funct_fields;
        #1;

        if ({alu_control, alu_src, reg_write, wb_sel} !== expected) begin
            $error("Control failed: got %0b, expected %0b", {alu_control, alu_src, reg_write, wb_sel}, expected);
            errors += 1;
        end
    end
endtask

initial begin

    // R-type arithmetic and bitwise operations
    check_control(OP_REG, 10'b0000000_000, {ALU_ADD, REG_REG, WRITE_ALU});
    check_control(OP_REG, 10'b0100000_000, {ALU_SUB, REG_REG, WRITE_ALU});
    check_control(OP_REG, 10'b0000000_111, {ALU_AND, REG_REG, WRITE_ALU});
    check_control(OP_REG, 10'b0000000_110, {ALU_OR, REG_REG, WRITE_ALU});
    check_control(OP_REG, 10'b0000000_100, {ALU_XOR, REG_REG, WRITE_ALU});

    // I-type arithmetic and bitwise operations
    check_control(OP_IMM, 10'b0000000_000, {ALU_ADD, REG_IMM, WRITE_ALU});
    check_control(OP_IMM, 10'b0000000_100, {ALU_XOR, REG_IMM, WRITE_ALU});
    check_control(OP_IMM, 10'b0000000_110, {ALU_OR, REG_IMM, WRITE_ALU});
    check_control(OP_IMM, 10'b0000000_111, {ALU_AND, REG_IMM, WRITE_ALU});

    // Negative ADDI immediate
    check_control(OP_IMM, 10'b1111111_000, {ALU_ADD, REG_IMM, WRITE_ALU});

    // Invalid funct7
    check_control(OP_REG, 10'b1111111_000, {ALU_ADD, REG_REG, WRITE_NONE});

    // Invalid opcode
    check_control(7'b1111111, 10'b0000000_000, {ALU_ADD, REG_REG, WRITE_NONE});

    // R-type shifts and comparisons
    check_control(OP_REG, 10'b0000000_001, {ALU_SLL, REG_REG, WRITE_ALU});
    check_control(OP_REG, 10'b0000000_011, {ALU_SLTU, REG_REG, WRITE_ALU});
    check_control(OP_REG, 10'b0000000_101, {ALU_SRL, REG_REG, WRITE_ALU});
    check_control(OP_REG, 10'b0100000_101, {ALU_SRA, REG_REG, WRITE_ALU});

    // I-type shifts and comparisons
    check_control(OP_IMM, 10'b0000000_010, {ALU_SLT, REG_IMM, WRITE_ALU});
    check_control(OP_IMM, 10'b0000000_011, {ALU_SLTU, REG_IMM, WRITE_ALU});
    check_control(OP_IMM, 10'b0000000_001, {ALU_SLL, REG_IMM, WRITE_ALU});
    check_control(OP_IMM, 10'b0000000_101, {ALU_SRL, REG_IMM, WRITE_ALU});
    check_control(OP_IMM, 10'b0100000_101, {ALU_SRA, REG_IMM, WRITE_ALU});

    // Invalid shift-immediates
    check_control(OP_IMM, 10'b0100000_001, {ALU_ADD, REG_IMM, WRITE_NONE});
    check_control(OP_IMM, 10'b1000000_101, {ALU_ADD, REG_IMM, WRITE_NONE});

    // U-type instructions
    check_control(OP_LUI, 10'b1010101_101, {ALU_ADD, REG_IMM, WRITE_IMM});
    check_control(OP_AUIPC, 10'b1010101_101, {ALU_ADD, PC_IMM, WRITE_ALU});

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
