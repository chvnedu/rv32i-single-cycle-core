`timescale 1ns/1ps

module tb_instruction_decoder();
    reg [31:0] instruction;
    wire [6:0] opcode;
    wire [4:0] rd;
    wire [2:0] funct3;
    wire [4:0] rs1;
    wire [4:0] rs2;
    wire [6:0] funct7;
    wire [11:0] imm;
    wire [31:0] imm_extended;

instruction_decoder dut (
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

task check_decode;
    input[31:0] inst;
    input [31:0] expected;

    begin
        instruction = inst;
        #1;
        case(inst[6:0])
            7'b0110011: 
            check_r_type(inst, expected);
            7'b0010011: 
            check_i_type(inst, expected);
            default:
            $fatal(1, "Unexpected instruction type %h", inst[6:0]);
        endcase
    end
endtask

task check_r_type;
    input [31:0] inst;
    input [31:0] expected;
    begin
        if ({funct7, rs2, rs1, funct3, rd, opcode} !== expected) begin
            $fatal(1, "Decode failed for instruction %h", inst);
        end
    end
endtask

task check_i_type;
    input [31:0] inst;
    input [31:0] expected;
    begin
        if ({imm, rs1, funct3, rd, opcode} !== expected) begin
            $fatal(1, "Decode failed for instruction %h", inst);
        end
    end
endtask

task check_sign_extension;
    input [31:0] inst;
    input [31:0] expected;
    begin
        instruction = inst;
        #1;
        if (imm_extended !== expected) begin
            $fatal(1, "Sign extension failed: got %h, expected %h", imm_extended, expected);
        end
    end
endtask

initial begin
    //R-type field extraction
    check_decode(32'h002081b3, {7'h00, 5'd2, 5'd1, 3'b000, 5'd3, 7'h33});
    check_decode(32'h402081b3, {7'h20, 5'd2, 5'd1, 3'b000, 5'd3, 7'h33});
    
    //I-type field extraction
    check_decode(32'hffc08193, {12'hffc, 5'd1, 3'b000, 5'd3, 7'h13});
    check_sign_extension(32'hffc08193, 32'hfffffffc);

    check_decode(32'h00A00093, {12'h00A, 5'd0, 3'b000, 5'd1, 7'h13});
    check_sign_extension(32'h00A00093, 32'h0000000A);
    
    // Maximum positive immediate (+2047)
    check_sign_extension(32'h7FF00093, 32'h000007FF);

    // Minimum negative immediate (-2048)
    check_sign_extension(32'h80000093, 32'hFFFFF800);

    $display("ALL INSTRUCTION DECODER TESTS PASSED");
    $finish;
end

initial begin
    #500;
    $fatal(1, "TIMEOUT: Instruction Decoder Testbench did not complete");
end

endmodule
