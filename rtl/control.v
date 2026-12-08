`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 08.12.2026 13:05:38
// Design Name: 
// Module Name: control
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

//INPUTS: the instruction(we use opcode, funct3, and bit30)
//OUTPUTS: RegWrite, MemRead, MemWrite, MemToReg, ALUSrc, Branch, alu_control
module control(
    input [31:0]instr,
    output reg RegWrite, //write result to register?
    output reg MemRead, //read data memory?
    output reg MemWrite, //write data memory?
    output reg MemToReg, //1 = write memory data back, 0=ALU result
    output reg ALUSrc, //ALU input B is the immediate, 0=register
    output reg Branch, //is this a branch?
    output reg [2:0] alu_control //which ALU operation
    );
    
    wire [6:0] opcode = instr[6:0];
    wire [2:0] funct3 = instr[14:12];
    wire bit30 = instr[30]; //tells add from sub
    
    always@(*) begin
        //defaults first: every output gets a value in every case,
        //so no latches are created.
        RegWrite = 0; MemRead=0; MemWrite = 0;
        MemToReg =0; ALUSrc =0; Branch = 0;
        alu_control=0;
        
        case(opcode)
            7'b0110011:begin //R-type:add,sub,and,or
                RegWrite=1;
                case(funct3)
                    3'b000: alu_control = bit30?3'b001:3'b00; //sub:add
                    3'b111: alu_control = 3'b010;
                    3'b110: alu_control = 3'b011;
                endcase
            end
            
            7'b0010011:begin //addi
                RegWrite=1; ALUSrc=1; //ALU adds register+immediate
            end
            
            7'b0000011:begin //lw
                RegWrite=1; MemRead=1; MemToReg=1; ALUSrc=1;
            end
            
            7'b0100011:begin //sw
                MemWrite =1; ALUSrc=1;
            end
            
            7'b1100011:begin //beq
                Branch =1;
                alu_control = 3'b001; //sub to compare
            end
            
            default:; //unknown instr do nothing
        endcase
    end
            
endmodule
