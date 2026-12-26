`timescale 1ns/1ps

module tb_cpu ();
    reg clk;
    reg reset;
    wire [31:0] pc_out;
    wire [31:0] instruction;
    wire [31:0] alu_result;
    integer i;
    integer errors = 0;

    `include "alu_defs.vh"
    `include "control_defs.vh"
    localparam WRITE_ALU = 2'b1_0, WRITE_IMM = 2'b1_1, WRITE_NONE = 2'b0_0;
    cpu dut (
    .clk(clk),
    .reset(reset),
    .pc_out(pc_out),
    .instruction(instruction),
    .alu_result(alu_result)
    );

    initial begin
        clk = 0;
        forever begin
            #5 clk = ~clk;
        end
    end

    task check_fetch;
        input [31:0] expected_pc;
        input [31:0] expected_instruction;

        begin
            if ({pc_out, instruction} !== {expected_pc, expected_instruction}) begin
                $error("Fetch failed: Expected instruction=%h at PC %d, Got instruction=%h at PC %d",
                expected_instruction, expected_pc, instruction, pc_out);
                errors += 1;
            end
        end
    endtask

    task check_control;
        input [1:0] expected_alu_src;
        input [3:0] expected_alu_control;
        input [1:0] expected_write;

        begin
            if ({dut.alu_src, dut.alu_control, dut.reg_write, dut.wb_sel} !==
                {expected_alu_src,  expected_alu_control, expected_write}) begin

                $error("Control failed at PC=%0d: got %0b expected %0b",
                    pc_out,
                    {dut.alu_src, dut.alu_control, dut.reg_write, dut.wb_sel},
                    {expected_alu_src, expected_alu_control, expected_write});
                errors += 1;
            end
        end
    endtask

    task check_register;
        input [4:0] reg_index;
        input [31:0] expected;

        begin
            if (dut.reg_file.registers[reg_index] !== expected) begin
                $error("Register x%0d: got %h, expected %h", reg_index, dut.reg_file.registers[reg_index], expected);
                errors += 1;
            end
        end
    endtask

    // Register checks verify the completed instruction.
    // Fetch and control checks verify the next instruction.
    initial begin
        reset = 1;

        @(posedge clk);
        #1;
        check_fetch(32'd0, 32'h00A00093);
        check_control(REG_IMM, ALU_ADD, WRITE_ALU);

        reset = 0;

        // ADDI x1, x0, 10
        @(posedge clk);
        #1;
        check_fetch(32'd4, 32'h01400113);
        check_register(5'd1, 32'd10);
        check_control(REG_IMM, ALU_ADD, WRITE_ALU);

        // ADDI x2, x0, 20
        @(posedge clk);
        #1;
        check_fetch(32'd8, 32'h002081B3);
        check_register(5'd2, 32'd20);
        check_control(REG_REG, ALU_ADD, WRITE_ALU);

        // ADD x3, x1, x2
        @(posedge clk);
        #1;
        check_register(5'd3, 32'd30);
        check_fetch(32'd12, 32'h40110233);
        check_control(REG_REG, ALU_SUB, WRITE_ALU);

        // SUB x4, x2, x1
        @(posedge clk);
        #1;
        check_register(5'd4, 32'd10);
        check_fetch(32'd16, 32'h0011F2B3);
        check_control(REG_REG, ALU_AND, WRITE_ALU);

        // AND x5, x3, x1
        @(posedge clk);
        #1;
        check_register(5'd5, 32'd10);
        check_fetch(32'd20, 32'h0011E333);
        check_control(REG_REG, ALU_OR, WRITE_ALU);

        // OR x6, x3, x1
        @(posedge clk);
        #1;
        check_register(5'd6, 32'd30);
        check_fetch(32'd24, 32'h0011C3B3);
        check_control(REG_REG, ALU_XOR, WRITE_ALU);

        // XOR x7, x3, x1
        @(posedge clk);
        #1;
        check_register(5'd7, 32'd20);
        check_fetch(32'd28, 32'hFFC08413);
        check_control(REG_IMM, ALU_ADD, WRITE_ALU);

        // ADDI x8, x1, -4
        @(posedge clk);
        #1;
        check_register(5'd8, 32'd6);

        // ADDI x0, x0, 123
        check_fetch(32'd32, 32'h07B00013);
        check_control(REG_IMM, ALU_ADD, WRITE_ALU);

        // Attempted write to x0
        @(posedge clk);
        #1;
        check_register(5'd0, 32'd0);
        check_fetch(32'd36, 32'h80000493);
        check_control(REG_IMM, ALU_ADD, WRITE_ALU);

        // ADDI x9, x0, -2048
        @(posedge clk);
        #1;
        check_register(5'd9, 32'hFFFFF800);
        check_fetch(32'd40, 32'h7FF00513);
        check_control(REG_IMM, ALU_ADD, WRITE_ALU);

        // ADDI x10, x0, 2047
        @(posedge clk);
        #1;
        check_register(5'd10, 32'd2047);
        check_fetch(32'd44, 32'h04D00F93);
        check_control(REG_IMM, ALU_ADD, WRITE_ALU);

        // ADDI x31, x0, 77
        @(posedge clk);
        #1;
        check_register(5'd31, 32'd77);
        check_fetch(32'd48, 32'hFFFFFFFF);
        check_control(REG_REG, ALU_ADD, WRITE_NONE);

        // Invalid instruction must not write
        @(posedge clk);
        #1;
        check_register(5'd31, 32'd77);
        check_fetch(32'd52, 32'h00B0C593);
        check_control(REG_IMM, ALU_XOR, WRITE_ALU);

        // XORI x11, x1, 11
        @(posedge clk);
        #1;
        check_register(5'd11, 32'd1);
        check_fetch(32'd56, 32'h00247613);
        check_control(REG_IMM, ALU_AND, WRITE_ALU);

        // ANDI x12, x8, 2
        @(posedge clk);
        #1;
        check_register(5'd12, 32'd2);
        check_fetch(32'd60, 32'h00306693);
        check_control(REG_IMM, ALU_OR, WRITE_ALU);

        // ORI x13, x0, 3
        @(posedge clk);
        #1;
        check_register(5'd13, 32'd3);
        check_fetch(32'd64, 32'hFFF0C713);
        check_control(REG_IMM, ALU_XOR, WRITE_ALU);

        // XORI x14, x1, -1
        @(posedge clk);
        #1;
        check_register(5'd14, 32'hFFFFFFF5);
        check_fetch(32'd68, 32'h00A4A7B3);
        check_control(REG_REG, ALU_SLT, WRITE_ALU);

        // SLT x15, x9, x10
        @(posedge clk);
        #1;
        check_register(5'd15, 32'd1);
        check_fetch(32'd72, 32'h00A4B833);
        check_control(REG_REG, ALU_SLTU, WRITE_ALU);

        // SLTU x16, x9, x10
        @(posedge clk);
        #1;
        check_register(5'd16, 32'd0);
        check_fetch(32'd76, 32'h00C418B3);
        check_control(REG_REG, ALU_SLL, WRITE_ALU);

        // SLL x17, x8, x12
        @(posedge clk);
        #1;
        check_register(5'd17, 32'd24);
        check_fetch(32'd80, 32'h01F4D933);
        check_control(REG_REG, ALU_SRL, WRITE_ALU);

        // SRL x18, x9, x31
        @(posedge clk);
        #1;
        check_register(5'd18, 32'h0007FFFF);
        check_fetch(32'd84, 32'h4064D9B3);
        check_control(REG_REG, ALU_SRA, WRITE_ALU);

        // SRA x19, x9, x6
        @(posedge clk);
        #1;
        check_register(5'd19, 32'hFFFFFFFF);
        check_fetch(32'd88, 32'h0019AA13);
        check_control(REG_IMM, ALU_SLT, WRITE_ALU);

        // SLTI x20, x19, 1
        @(posedge clk);
        #1;
        check_register(5'd20, 32'd1);
        check_fetch(32'd92, 32'h0029BA93);
        check_control(REG_IMM, ALU_SLTU, WRITE_ALU);

        // SLTIU x21, x19, 2
        @(posedge clk);
        #1;
        check_register(5'd21, 32'd0);
        check_fetch(32'd96, 32'h01F59B13);
        check_control(REG_IMM, ALU_SLL, WRITE_ALU);

        // SLLI x22, x11, 31
        @(posedge clk);
        #1;
        check_register(5'd22, 32'h80000000);
        check_fetch(32'd100, 32'h0005DB93);
        check_control(REG_IMM, ALU_SRL, WRITE_ALU);

        // SRLI x23, x11, 0
        @(posedge clk);
        #1;
        check_register(5'd23, 32'd1);
        check_fetch(32'd104, 32'h404B5C13);
        check_control(REG_IMM, ALU_SRA, WRITE_ALU);

        // SRAI x24, x22, 4
        @(posedge clk);
        #1;
        check_register(5'd24, 32'hF8000000);
        check_fetch(32'd108, 32'h0A11EC97);
        check_control(PC_IMM, ALU_ADD, WRITE_ALU);

        // U-type instructions

        // AUIPC x25, 0xA11E
        @(posedge clk);
        #1;
        check_register(5'd25, 32'h0A11E06C);
        check_fetch(32'd112, 32'hDEADCD37);
        check_control(REG_IMM, ALU_ADD, WRITE_IMM);

        // LUI x26, 0xDEADC
        @(posedge clk);
        #1;
        check_register(5'd26, 32'hDEADC000);
        check_fetch(32'd116, 32'hEEFD0D93);
        check_control(REG_IMM, ALU_ADD, WRITE_ALU);

        // ADDI x27, x26, -273
        @(posedge clk);
        #1;
        check_register(5'd27, 32'hDEADBEEF);
        check_fetch(32'd120, 32'h00000E17);
        check_control(PC_IMM, ALU_ADD, WRITE_ALU);

        // AUIPC x28, 0
        @(posedge clk);
        #1;
        check_register(5'd28, 32'h00000078);
        check_fetch(32'd124, 32'h0DEAD037);
        check_control(REG_IMM, ALU_ADD, WRITE_IMM);

        // LUI x0, 0xDEAD
        @(posedge clk);
        #1;
        check_register(5'd0, 32'd0);
        check_fetch(32'd128, 32'h00000000);

        // Register preservation
        check_register(5'd0, 32'd0);
        check_register(5'd1, 32'd10);
        check_register(5'd2, 32'd20);
        check_register(5'd3, 32'd30);
        check_register(5'd4, 32'd10);
        check_register(5'd5, 32'd10);
        check_register(5'd6, 32'd30);
        check_register(5'd7, 32'd20);
        check_register(5'd8, 32'd6);
        check_register(5'd9, 32'hFFFFF800);
        check_register(5'd10, 32'd2047);
        check_register(5'd31, 32'd77);

        // Reset processor
        reset = 1;

        @(posedge clk);
        #1;

        check_fetch(32'd0, 32'h00A00093);

        // Verify all 32 registers are zero after reset
        for (i = 0; i < 32; i = i + 1) begin
            check_register(i[4:0], 32'd0);
        end

        // Restart execution
        reset = 0;

        @(posedge clk);
        #1;

        check_fetch(32'd4, 32'h01400113);
        check_register(5'd1, 32'd10);

        if (errors == 0) begin
            $display("ALL CPU VERIFICATION TESTS PASSED");
        end else begin
            $fatal(1, "%0d CPU VERIFICATION TEST(S) FAILED", errors);
        end
        $finish;
    end

    initial begin
        #500;
        $fatal(1, "TIMEOUT: CPU Testbench did not complete");
    end
endmodule
