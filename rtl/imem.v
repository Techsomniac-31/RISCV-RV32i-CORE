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
        // ---- Part 3: all six branches ----
        mem[17] = 32'hFFF00813;   // addi x16, x0, -1   (x16 = 0xFFFFFFFF)

        // Taken branches: each skips an "addi xN,x0,99". xN must stay 0.
        mem[18] = 32'h00108463;   // beq  x1,  x1,  +8   (5 == 5)
        mem[19] = 32'h06300893;   // addi x17, x0, 99    (skipped)
        mem[20] = 32'h00209463;   // bne  x1,  x2,  +8   (5 != 3)
        mem[21] = 32'h06300913;   // addi x18, x0, 99    (skipped)
        mem[22] = 32'h00184463;   // blt  x16, x1,  +8   (-1 < 5 signed)
        mem[23] = 32'h06300993;   // addi x19, x0, 99    (skipped)
        mem[24] = 32'h0020D463;   // bge  x1,  x2,  +8   (5 >= 3)
        mem[25] = 32'h06300A13;   // addi x20, x0, 99    (skipped)
        mem[26] = 32'h01016463;   // bltu x2,  x16, +8   (3 < 0xFFFFFFFF unsigned)
        mem[27] = 32'h06300A93;   // addi x21, x0, 99    (skipped)
        mem[28] = 32'h00187463;   // bgeu x16, x1,  +8   (0xFFFFFFFF >= 5 unsigned)
        mem[29] = 32'h06300B13;   // addi x22, x0, 99    (skipped)

        // Not-taken branches: the next addi runs. xM must become 1.
        mem[30] = 32'h00208463;   // beq  x1,  x2,  +8   (5 == 3 false)
        mem[31] = 32'h00100B93;   // addi x23, x0, 1
        mem[32] = 32'h00109463;   // bne  x1,  x1,  +8   (5 != 5 false)
        mem[33] = 32'h00100C13;   // addi x24, x0, 1
        mem[34] = 32'h0100C463;   // blt  x1,  x16, +8   (5 < -1 false)
        mem[35] = 32'h00100C93;   // addi x25, x0, 1
        mem[36] = 32'h00185463;   // bge  x16, x1,  +8   (-1 >= 5 false)
        mem[37] = 32'h00100D13;   // addi x26, x0, 1
        mem[38] = 32'h00286463;   // bltu x16, x2,  +8   (0xFFFFFFFF < 3 false)
        mem[39] = 32'h00100D93;   // addi x27, x0, 1
        mem[40] = 32'h01017463;   // bgeu x2,  x16, +8   (3 >= 0xFFFFFFFF false)
        mem[41] = 32'h00100E13;   // addi x28, x0, 1
    end

    assign instr = mem[addr[7:2]];   // word index = address / 4
endmodule