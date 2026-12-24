`timescale 1ns/1ps

module alu (
    input [3:0] alu_control,
    input [31:0] a, 
    input [31:0] b, 
    output reg [31:0] result
);
`include "alu_defs.vh"

always@(*) begin
    case (alu_control)
    ALU_ADD: result = a + b;
    ALU_SUB: result = a - b;
    ALU_AND: result = a & b;
    ALU_OR: result = a | b;
    ALU_XOR: result = a ^ b;
    ALU_SLL: result = a << b[4:0];
    ALU_SLT: result = {31'd0, $signed(a) < $signed(b)};
    ALU_SLTU: result = {31'd0, (a < b)};
    ALU_SRL: result = a >> b[4:0];
    ALU_SRA: result = $signed(a) >>> b[4:0];
    default: result = 32'd0;
    endcase
end

endmodule
