`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 07.12.2026 23:40:42
// Design Name: 
// Module Name: regfile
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


//Three rules the hardware must follow:
//Reads are instant (no clock needed).
//Writes happen only on the rising clock edge, and only if we = 1.
//x0 always reads 0, and writes to x0 are ignored.


//Register File: 32 registers X 32 bits
//2 read ports (rs1,rs2), 1 write port(rd)
module regfile(
    input clk, //clock: writes happen on the rising edge
    input we, //write enable (RegWrite from CU)
    input [4:0] rs1,rs2, //register NUMBERS to read
    input [4:0]rd, //register NUMBER to write
    input [31:0] wd, //DATA to write
    input [31:0] rd1, rd2 //DATA read out
    );
    
    //32 registers, each 32 bits wide (real storage: FF)
    reg[31:0] regs [0:31];
    
    //simulation only: start all regs at 0 instead of unknown (x)
    integer i;
    initial begin
        for(i=0;i<32;i=i+1)
            regs[i]=32'b0;
    end
    
    //READ: combinational. If the number is 0, output 0(x0 rule).
    assign rd1 = (rs1 == 5'd0)?32'b0:regs[rs1];
    assign rd2 = (rs2 == 5'd0)?32'b0:regs[rs2];
    
    //WRITE:sequential. Only on the risng clock edge, never to x0.
    always@(posedge clk)begin
        if(we && rd !=5'd0)
            regs[rd]<=wd;
    end
endmodule
