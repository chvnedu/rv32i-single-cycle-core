`timescale 1ns/1ps

module tb_register_file();
reg clk;
reg reset;
reg [4:0] rs1;
reg [4:0] rs2;
reg [4:0] rd;
reg [31:0] wd;
reg reg_write;
wire [31:0] rd1;
wire [31:0] rd2;
integer errors = 0;

register_file dut (
    .clk(clk),
    .reset(reset),
    .rs1(rs1),
    .rs2(rs2),
    .rd(rd),
    .wd(wd),
    .reg_write(reg_write),
    .rd1(rd1),
    .rd2(rd2)
);
 
task check_reads;
    input integer r_sel;
    input [4:0] addr;
    input [31:0] expected;

    begin
        if (r_sel == 1) begin
            rs1 = addr;
            #1;

            if (rd1 !== expected) begin
            $error("Register x%0d: Got %0d Expected %0d", addr, rd1, expected);
            errors += 1;
            end
        end
        else if (r_sel == 2) begin
            rs2 = addr;
            #1 if (rd2 !== expected) begin
            $error("Register x%0d: Got %0d Expected %0d", addr, rd2, expected);
            errors += 1;
            end
        end else begin
            $error("Invalid Register Select %0d:", r_sel);
            errors += 1;
        end
    end
    
endtask

task write_registers;
    input [4:0] addr;
    input [31:0] data;
    input enable;

    begin
        @(negedge clk);
        rd = addr;
        reg_write = enable;
        wd = data;
        @(posedge clk) #1 reg_write = 1'b0;
    end
endtask

initial begin
    clk = 1'b0;
    forever begin
        #5 clk = ~clk;
    end
end

initial begin
    reset = 1'b1;
    reg_write = 1'b0;
    rs1 = 5'd0;
    rs2 = 5'd0;
    rd = 5'd0;
    wd = 32'd0;
    @(posedge clk) #1 reset = 1'b0;
    // Initial reset - all registers == 0
    check_reads(1, 5'd0, 32'd0);
    check_reads(1, 5'd5, 32'd0);
    check_reads(1, 5'd31, 32'd0);
    //Clocked write and read
    write_registers(5'd5, 32'h12345678, 1'b1);
    check_reads(1, 5'd5, 32'h12345678);
    //Independent reads 
    write_registers(5'd5, 32'h12, 1'b1);
    write_registers(5'd9, 32'h34, 1'b1);
    #1
    check_reads(1, 5'd5, 32'h12);
    check_reads(2, 5'd9, 32'h34);
    check_reads(2, 5'd5, 32'h12);
    check_reads(1, 5'd9, 32'h34);
    //x0 write protection
    write_registers(5'd0, 32'hffffffff, 1'b1);
    check_reads(1, 5'd0, 32'd0);
    check_reads(2, 5'd0, 32'd0);
    
    // Disabled write protection
    write_registers(5'd5, 32'd7, 1'b1);
    write_registers(5'd5, 32'd9, 1'b0);
    check_reads(1, 5'd5, 32'd7);

    //Reset clears existing data
    write_registers(5'd5, 32'd7, 1'b1);
    write_registers(5'd31, 32'd9, 1'b1);
    @(negedge clk) reset = 1'b1;
    @(posedge clk) #1;
    check_reads(1, 5'd5, 32'd0);
    check_reads(2, 5'd31, 32'd0);
    reset = 1'b0;

    //Reads without clock edge
    write_registers(5'd5, 32'd7, 1'b1);
    write_registers(5'd6, 32'd9, 1'b1);
    @(negedge clk);
    check_reads(1, 5'd5, 32'd7);
    check_reads(2, 5'd6, 32'd9);

    //Back to Back Writes & Finite Addresses
    write_registers(5'd1, 32'd1, 1'b1);
    write_registers(5'd31, 32'hffffffff , 1'b1);
    check_reads(1, 5'd1, 32'd1);
    check_reads(2, 5'd31, 32'hffffffff);

    if(errors == 0) begin
        $display("ALL REGISTER FILE TESTS PASSED");
    end else begin
        $fatal(1, "FAIL: %0d REGISTER FILE TEST(S) FAILED", errors);
    end
    $finish;
end

initial begin
    #500;
    $fatal(1, "TIMEOUT: tb_register_file did not complete");
end
endmodule
