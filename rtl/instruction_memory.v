`timescale 1ns/1ps

module instruction_memory #(
    parameter DEPTH = 32,
    parameter MEM_FILE = "program.mem"
)(
    input [31:0] addr,
    output reg [31:0] instruction
);

reg [31:0] memory [0:DEPTH-1];

initial begin: init_memory
    integer i;
    for (i = 0; i < DEPTH; i = i + 1) begin
        memory[i] = 32'h00000000;
    end

    $readmemh(MEM_FILE, memory);
end

always@(*) begin
    if (addr[1:0] == 2'b00 && addr[31:2] < DEPTH) begin
    instruction = memory[addr[6:2]];
    end else begin
        instruction = 32'h00000000;
    end
end

endmodule
