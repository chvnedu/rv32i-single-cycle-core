`timescale 1ns/1ps

module cpu (
    input clk,
    input reset,
    output [31:0] pc_out,
    output [31:0] instruction,
    output[31:0] alu_result
);

// decoded
wire [6:0] opcode;
wire [4:0] rd, rs1, rs2;
wire [2:0] funct3;
wire [6:0] funct7;
wire [11:0] imm;
wire [31:0] imm_extended;

// control
wire [2:0] alu_control;
wire alu_src;
wire reg_write;

// register files
wire [31:0] rd1;
wire [31:0] rd2;

// alu
wire [31:0] alu_b;

pc program_counter(
    .clk(clk),
    .reset(reset),
    .pc_out(pc_out)
);

instruction_memory imem(
    .addr(pc_out),
    .instruction(instruction)
);

instruction_decoder id (
    .instruction(instruction),
    .opcode(opcode),
    .rd(rd),
    .funct3(funct3),
    .rs1(rs1),
    .rs2(rs2),
    .funct7(funct7),
    .imm(imm),
    .imm_extended(imm_extended)
);

control_unit control_u(
    .opcode(opcode),
    .funct3(funct3),
    .funct7(funct7),
    .alu_control(alu_control),
    .alu_src(alu_src),
    .reg_write(reg_write)
);

register_file reg_file (
    .clk(clk),
    .reset(reset),
    .rs1(rs1),
    .rs2(rs2),
    .rd(rd),
    .wd(alu_result),
    .reg_write(reg_write),
    .rd1(rd1),
    .rd2(rd2)
);

assign alu_b = alu_src ? imm_extended : rd2;
alu alu_inst (
    .alu_control(alu_control),
    .a(rd1),
    .b(alu_b),
    .result(alu_result)
);

endmodule
