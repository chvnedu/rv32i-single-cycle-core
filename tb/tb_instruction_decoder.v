`timescale 1ns/1ps

module tb_instruction_decoder();
    reg [31:0] instruction;
    wire [6:0] opcode;
    wire [4:0] rd;
    wire [2:0] funct3;
    wire [4:0] rs1;
    wire [4:0] rs2;
    wire [6:0] funct7;
    wire [31:0] imm_value;
    integer errors = 0;
localparam OP_REG = 7'b0110011, OP_IMM = 7'b0010011;
localparam OP_LUI = 7'b0110111, OP_AUIPC = 7'b0010111;

instruction_decoder dut (
    .instruction(instruction),
    .opcode(opcode),
    .rd(rd),
    .funct3(funct3),
    .rs1(rs1),
    .rs2(rs2),
    .funct7(funct7),
    .imm_value(imm_value)
);

task check_decode;
    input[31:0] inst;
    input [31:0] expected;

    begin
        instruction = inst;
        #1;
        case(inst[6:0])
            OP_REG: check_r_type(inst, expected);
            OP_IMM: check_i_type(inst, expected);
            OP_LUI: check_u_type(inst, expected);
            OP_AUIPC: check_u_type(inst, expected);
            default: begin
                $error("Unexpected instruction type %h", inst[6:0]);
                errors += 1;
            end
        endcase
    end
endtask

task check_r_type;
    input [31:0] inst;
    input [31:0] expected;
    begin
        if ({funct7, rs2, rs1, funct3, rd, opcode} !== expected) begin
            $error("Decode failed for instruction %h", inst);
            errors += 1;
        end
    end
endtask

task check_i_type;
    input [31:0] inst;
    input [31:0] expected;
    begin
        if ({imm_value[11:0], rs1, funct3, rd, opcode} !== expected) begin
            $error("Decode failed for instruction %h", inst);
            errors += 1;
        end
    end
endtask

task check_u_type;
    input [31:0] inst;
    input [31:0] expected;
    begin
        if ({imm_value[31:12], rd, opcode} !== expected) begin
            $error("Decode failed for instruction %h", inst);
            errors += 1;
        end else if (imm_value[11:0] !== 12'b0) begin
            $error("U-type immediate failed for %h: expected lower bits %0b, got %0b", inst, 12'd0, imm_value[11:0]);
            errors += 1;
        end
    end
endtask

task check_sign_extension;
    input [31:0] inst;
    input [31:0] expected;
    begin
        instruction = inst;
        #1;
        if (imm_value !== expected) begin
            $error("Sign extension failed: got %h, expected %h", imm_value, expected);
            errors += 1;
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

    // U-type immediate construction
    check_decode(32'h123452B7, {20'h12345, 5'd5, OP_LUI});
    check_decode(32'h00000337, {20'h00000, 5'd6, OP_LUI});
    check_decode(32'hFFFFF3B7, {20'hFFFFF, 5'd7, OP_LUI});

    // AUIPC immediate extraction
    check_decode(32'h12345417, {20'h12345, 5'd8, OP_AUIPC});
    check_decode(32'h80000497, {20'h80000, 5'd9, OP_AUIPC});

    if(errors == 0)
    $display("ALL INSTRUCTION DECODER TESTS PASSED");
    else
    $fatal(1, "%0d INSTRUCTION DECODER TEST(S) FAILED", errors);
    $finish;
end

initial begin
    #500;
    $fatal(1, "TIMEOUT: Instruction Decoder Testbench did not complete");
end

endmodule
