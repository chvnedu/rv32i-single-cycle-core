`timescale 1ns/1ps

module register_file (
    input clk,
    input reset,
    input [4:0] rs1,
    input [4:0] rs2,
    input [4:0] rd,
    input [31:0] wd,
    input reg_write,
    output [31:0] rd1,
    output [31:0] rd2
);

reg [31:0] registers[0:31];

assign rd1 = (rs1 == 5'd0) ? 32'd0 : registers[rs1];
assign rd2 = (rs2 == 5'd0) ? 32'd0 : registers[rs2];

integer i;
always @(posedge clk) begin
    if(reset == 1'b1) begin
        for(i = 0; i < 32; i = i + 1) begin
            registers[i] <= 32'd0;
        end 
    end else if (reg_write == 1'b1 && rd != 0) begin
        registers[rd] <= wd;
    end
end

endmodule
