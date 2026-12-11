`timescale 1ns / 1ps

// Instruction memory: PC in, instruction out.
// The program is loaded from program.mem when the simulation starts.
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

        // Then load the program from the file over the top
        $readmemh("program.mem", mem);
    end

    assign instr = mem[addr[7:2]];   // word index = address / 4
endmodule