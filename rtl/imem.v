`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 08.12.2026 13:39:28
// Design Name: 
// Module Name: imem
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


// Instruction memory: PC in, instruction out. Holds a built-in test program.
module imem (
    input  [31:0] addr,
    output [31:0] instr
);
    reg [31:0] mem [0:63];
    integer i;

    initial begin
        for (i = 0; i < 64; i = i + 1)
            mem[i] = 32'h00000013;          // nop (addi x0,x0,0)

        mem[0] = 32'h00500093;              // addi x1, x0, 5
        mem[1] = 32'h00300113;              // addi x2, x0, 3
        mem[2] = 32'h002081B3;              // add  x3, x1, x2
        mem[3] = 32'h00302023;              // sw   x3, 0(x0)
        mem[4] = 32'h00002203;              // lw   x4, 0(x0)
        mem[5] = 32'h00418463;              // beq  x3, x4, +8  (skip next)
        mem[6] = 32'h06300293;              // addi x5, x0, 99  (should be skipped)
        mem[7] = 32'h00100313;              // addi x6, x0, 1
    end

    assign instr = mem[addr[7:2]];          // word index = address / 4
endmodule
