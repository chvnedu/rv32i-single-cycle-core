`timescale 1ns/1ps

module control_unit(
    input [6:0] opcode,
    input [2:0] funct3,
    input [6:0] funct7,

    output reg [2:0] alu_control,
    output reg alu_src,
    output reg reg_write
);

always @(*) begin
    alu_control = 3'b000;
    alu_src = 1'b0;
    reg_write = 1'b0;

    case({funct3, opcode})
    10'b000_0110011: begin 
        if (funct7 == 7'b0000000) begin
            alu_control = 3'b000; //ADD
            reg_write = 1'b1;
        end else if (funct7 == 7'b0100000) begin
            alu_control = 3'b001; //SUB
            reg_write = 1'b1;
        end 
    end

    10'b111_0110011: begin 
        if (funct7 == 7'b0000000) begin
            alu_control = 3'b010; //AND
            reg_write = 1'b1;
        end
    end
    
    10'b110_0110011: begin 
        if (funct7 == 7'b0000000) begin
            alu_control = 3'b011; //OR
            reg_write = 1'b1;
        end
    end
    
    10'b100_0110011: begin 
        if (funct7 == 7'b0000000) begin
            alu_control = 3'b100; //XOR
            reg_write = 1'b1;
        end
    end


    10'b000_0010011: begin //ADDI
        alu_control = 3'b000; 
        alu_src = 1'b1;
        reg_write = 1'b1;
    end

    default:
    reg_write = 1'b0;
    endcase   
end

endmodule
