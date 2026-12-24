`timescale 1ns/1ps

module tb_instruction_memory();

    reg [31:0] addr;
    wire [31:0] instruction;

    instruction_memory #(
        .DEPTH(32),
        .MEM_FILE("program.mem")
    ) dut (
        .addr(addr),
        .instruction(instruction)
    );

    task check_fetch;
        input [31:0] test_addr;
        input [31:0] expected;

        begin
            addr = test_addr;
            #1;

            if (instruction !== expected) begin
                $fatal(1, "Fetch failed at address %h: got %h, expected %h", test_addr, instruction, expected);
            end
        end
    endtask

    initial begin
        // Valid instructions
        check_fetch(32'd0,  32'h00A00093);
        check_fetch(32'd4,  32'h01400113);
        check_fetch(32'd8,  32'h002081B3);
        check_fetch(32'd12, 32'h40110233);
        check_fetch(32'd28, 32'hFFC08413);
        check_fetch(32'd32, 32'h07B00013);
        check_fetch(32'd36, 32'h80000493);
        check_fetch(32'd48, 32'hFFFFFFFF);

        // Unused but valid memory addresses
        check_fetch(32'd52, 32'h00B0C593);
        check_fetch(32'd104, 32'h404B5C13);
        check_fetch(32'd108, 32'h00000000);
        check_fetch(32'd124, 32'h00000000);

        // Out-of-bounds
        check_fetch(32'd128, 32'h00000000);

        // Unaligned address
        check_fetch(32'd6, 32'h00000000);

        $display("ALL INSTRUCTION MEMORY TESTS PASSED");
        $finish;
    end

    initial begin
        #500;
        $fatal(1, "TIMEOUT: Instruction Memory Testbench did not complete");
    end

endmodule
