`timescale 1ns / 1ps

// Instruction memory: PC in, instruction out. Holds a built-in test program.
module imem (
    input  [31:0] addr,
    output [31:0] instr
);
    reg [31:0] mem [0:63];
    integer i;

    initial begin
        // Fill everything with nops first (addi x0, x0, 0)
        for (i = 0; i < 64; i = i + 1)
            mem[i] = 32'h00000013;

        // ---- Part 1: arithmetic, memory, branch (from before) ----
        mem[0]  = 32'h00500093;   // addi x1, x0, 5
        mem[1]  = 32'h00300113;   // addi x2, x0, 3
        mem[2]  = 32'h002081B3;   // add  x3, x1, x2
        mem[3]  = 32'h00302023;   // sw   x3, 0(x0)
        mem[4]  = 32'h00002203;   // lw   x4, 0(x0)
        mem[5]  = 32'h00418463;   // beq  x3, x4, +8   (jump to mem[7])
        mem[6]  = 32'h06300293;   // addi x5, x0, 99   (skipped)
        mem[7]  = 32'h00100313;   // addi x6, x0, 1

        // ---- Part 2: lui, auipc, jal, jalr (new) ----
        mem[8]  = 32'h123453B7;   // lui   x7, 0x12345  -> x7 = 0x12345000
        mem[9]  = 32'h00001417;   // auipc x8, 1        -> x8 = 36 + 4096 = 4132
        mem[10] = 32'h008004EF;   // jal   x9, +8       -> x9 = 44, jump to mem[12]
        mem[11] = 32'h06300513;   // addi  x10, x0, 99  (skipped)
        mem[12] = 32'h00100593;   // addi  x11, x0, 1
        mem[13] = 32'h04000667;   // jalr  x12, 64(x0)  -> x12 = 56, jump to mem[16]
        mem[14] = 32'h06300713;   // addi  x14, x0, 99  (skipped)
        mem[16] = 32'h00700793;   // addi  x15, x0, 7
    end

    assign instr = mem[addr[7:2]];   // word index = address / 4
endmodule