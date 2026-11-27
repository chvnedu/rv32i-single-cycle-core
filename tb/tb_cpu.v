`timescale 1ns/1ps

module tb_cpu ();
    reg clk;
    reg reset;
    wire [31:0] pc_out;
    wire [31:0] instruction;
    
    cpu dut (
    .clk(clk),
    .reset(reset),
    .pc_out(pc_out),
    .instruction(instruction)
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
            if (pc_out !== expected_pc || instruction !== expected_instruction) begin
                $fatal(1, "Fetch failed: Expected instruction=%h at PC %d, Got instruction=%h at PC %d", expected_instruction, expected_pc, instruction, pc_out);
            end
        end
    endtask
    
    task check_control;
        input expected_alu_src;
        input [2:0] expected_alu_control;
        input expected_reg_write;

        begin
            if (dut.alu_src !== expected_alu_src ||
                dut.alu_control !== expected_alu_control ||
                dut.reg_write !== expected_reg_write) begin

                $fatal(1,
                    "Control failed at PC=%d: alu_src=%b alu_control=%b reg_write=%b",
                    pc_out, dut.alu_src, dut.alu_control, dut.reg_write);
            end
        end
    endtask

    task check_register;
        input [4:0] reg_index;
        input [31:0] expected;

        begin
            if (dut.reg_file.registers[reg_index] !== expected) begin
                $fatal(1,
                    "Register x%0d: got %h, expected %h",
                    reg_index,
                    dut.reg_file.registers[reg_index],
                    expected);
            end
        end
    endtask

    initial begin
        reset = 1;

        @(posedge clk);
        #1;
        check_fetch(32'd0, 32'h00A00093);
        check_control(1'b1, 3'b000, 1'b1);

        reset = 0;

        // ADDI x1, x0, 10
        @(posedge clk);
        #1;
        check_fetch(32'd4, 32'h01400113);
        check_register(5'd1, 32'd10);
        check_control(1'b1, 3'b000, 1'b1);

        // ADDI x2, x0, 20
        @(posedge clk);
        #1;
        check_fetch(32'd8, 32'h002081B3);
        check_register(5'd2, 32'd20);
        check_control(1'b0, 3'b000, 1'b1);

        // ADD x3, x1, x2
        @(posedge clk);
        #1;
        check_fetch(32'd12, 32'h00000000);
        check_register(5'd3, 32'd30);
        check_control(1'b0, 3'b000, 1'b0);

        // x0 remains zero
        check_register(5'd0, 32'd0);

        // Unsupported instruction at PC = 12
        @(posedge clk);
        #1;

        check_fetch(32'd16, 32'h00000000);
        check_register(5'd1, 32'd10);
        check_register(5'd2, 32'd20);
        check_register(5'd3, 32'd30);
        
        $display("ALL CPU INTEGRATION TESTS PASSED");
        $finish;
    end

    initial begin
        #500;
        $fatal(1, "TIMEOUT: CPU Testbench did not complete");
    end
endmodule
