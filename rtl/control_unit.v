`timescale 1ns/1ps

module control_unit(
    input [6:0] opcode,
    input [2:0] funct3,
    input [6:0] funct7,

    output reg [3:0] alu_control,
    output reg [1:0] alu_src,
    output reg reg_write,
    output reg wb_sel
);
`include "alu_defs.vh"
`include "control_defs.vh"

always @(*) begin
    alu_control = ALU_ADD;
    alu_src = REG_REG;
    reg_write = 1'b0;
    wb_sel = 1'b0;

    case(opcode)
    OP_REG: begin
        reg_write = 1'b1;
        case({funct7, funct3})
        10'b0000000_000: alu_control = ALU_ADD;
        10'b0100000_000: alu_control = ALU_SUB;
        10'b0000000_111: alu_control = ALU_AND;
        10'b0000000_110: alu_control = ALU_OR;
        10'b0000000_100: alu_control = ALU_XOR;
        10'b0000000_001: alu_control = ALU_SLL;
        10'b0000000_010: alu_control = ALU_SLT;
        10'b0000000_011: alu_control = ALU_SLTU;
        10'b0000000_101: alu_control = ALU_SRL;
        10'b0100000_101: alu_control = ALU_SRA;
        default: reg_write = 1'b0;
        endcase
    end
    OP_IMM: begin
        alu_src = REG_IMM;
        reg_write = 1'b1;
        case(funct3)
        3'b000: alu_control = ALU_ADD;
        3'b010: alu_control = ALU_SLT;
        3'b011: alu_control = ALU_SLTU;
        3'b100: alu_control = ALU_XOR;
        3'b110: alu_control = ALU_OR;
        3'b111: alu_control = ALU_AND;
        3'b001: if(funct7 == 7'b0000000) alu_control = ALU_SLL; else reg_write = 1'b0;
        3'b101: begin
            case(funct7)
            7'b0000000: alu_control = ALU_SRL;
            7'b0100000: alu_control = ALU_SRA;
            default: reg_write = 1'b0;
            endcase
        end

        default: reg_write = 1'b0;
        endcase
    end
    OP_LUI: begin
        wb_sel = 1'b1;
        reg_write = 1'b1;
        alu_src = REG_IMM;
    end
    OP_AUIPC: begin
        reg_write = 1'b1;
        alu_control = ALU_ADD;
        alu_src = PC_IMM;
    end
    default: reg_write = 1'b0;
    endcase
end

endmodule
