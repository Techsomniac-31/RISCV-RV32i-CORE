`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 08.12.2026 11:23:51
// Design Name: 
// Module Name: imm_gen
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

//Immediate generator:extracts the constant from the instruction
//and sign-extends it to 32 bits.

module imm_gen(
    input [31:0] instr, //full 32-bit instruction
    output reg [31:0] imm //the 32 bit constant
    );
    
    always@(*)begin
        case(instr[6:0]) //looking at the Opcode
            //I-type: addi(0010011),lw(0000011)
            7'b0010011,
            7'b0000011: imm = {{20{instr[31]}},instr[31:20]};
            
            //S-type: sw(0100011). Constant is split into 2 pieces
            7'b0100011: imm = {{20{instr[31]}},instr[31:25], instr[11:7]};
            
            //B-type: beq(1100011).Bits are scrambled; last bit is always 0.
            7'b1100011: imm = {{19{instr[31]}}, instr[31], instr[7], instr[30:25], instr[11:8],1'b0};
            
            default: imm=32'b0; //covers everything else(to avoid latches)
        endcase
    end
endmodule
