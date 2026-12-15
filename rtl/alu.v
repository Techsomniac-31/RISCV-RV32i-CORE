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


// ALU: all RV32I arithmetic/logic operations.
module alu (
    input  [31:0]     a,
    input  [31:0]     b,
    input  [3:0]      alu_control,   // widened from 3 to 4 bits
    output reg [31:0] result,
    output            zero
);

    wire [31:0] sum = a + b;
    wire ovf = (a[31] == b[31]) && (sum[31] != a[31]);   // signed overflow

    always @(*) begin
        case (alu_control)
            4'b0000: result = a + b;                                       // add
            4'b0001: result = a - b;                                       // sub
            4'b0010: result = a & b;                                       // and
            4'b0011: result = a | b;                                       // or
            4'b0100: result = a ^ b;                                       // xor
            4'b0101: result = a << b[4:0];                                 // sll
            4'b0110: result = a >> b[4:0];                                 // srl
            4'b0111: result = $signed(a) >>> b[4:0];                       // sra
            4'b1000: result = ($signed(a) < $signed(b)) ? 32'd1 : 32'd0;   // slt
            4'b1001: result = (a < b) ? 32'd1 : 32'd0;                     // sltu
                        4'b1010: result = ovf ? (a[31] ? 32'h80000000 : 32'h7FFFFFFF) : sum;   // sadd (custom)
            default: result = 32'b0;
        endcase
    end

    assign zero = (result == 32'b0);

endmodule
