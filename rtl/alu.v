`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 07.12.2026 18:33:59
// Design Name: 
// Module Name: alu
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module alu(
    input [31:0] a, // first operand
    input [31:0] b, // second operand
    input [2:0] alu_control, // which operation (comes from CU)
    output reg [31:0] result, // reg bcz assiged it is set inside always
    output zero // 1 when result is 0(used by beq)
    );
    
    always @(*) begin
        case (alu_control) //like MUX
            3'b000: result = a+b; //add(add,addi,lw,sw address)
            3'b001: result = a-b; //subtract(sub,beq comp)
            3'b010: result = a&b; //bitwise AND
            3'b011: result = a|b; //bitwise OR
            default: result = 32'b0; //covers unused codes & prevents accidental latches in synthesis
        endcase
    end
    
    assign zero = (result == 32'b0);
endmodule
