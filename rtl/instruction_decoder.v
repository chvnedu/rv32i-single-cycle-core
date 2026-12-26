`timescale 1ns/1ps

module instruction_decoder(
    input [31:0] instruction,
    output reg [6:0] opcode,
    output reg [4:0] rd,
    output reg [2:0] funct3,
    output reg [4:0] rs1,
    output reg [4:0] rs2,
    output reg [6:0] funct7,
    output reg [31:0] imm_value
);
localparam OP_LUI = 7'b0110111, OP_AUIPC = 7'b0010111;

reg [11:0] imm;
reg [31:0] imm_i;
reg [31:0] imm_u;

always@(*) begin
    opcode = instruction[6:0];
    rd = instruction[11:7];
    funct3 = instruction[14:12];
    rs1 = instruction[19:15];
    rs2 = instruction[24:20];
    funct7 = instruction[31:25];
    imm = instruction [31:20];
    imm_i = {{20{imm[11]}}, imm};
    imm_u = {instruction[31:12], 12'd0};
    case(opcode)
        OP_LUI: imm_value = imm_u;
        OP_AUIPC: imm_value = imm_u;
        default: imm_value = imm_i;
    endcase
end

endmodule
