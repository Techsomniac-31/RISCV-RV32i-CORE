`timescale 1ns / 1ps
module imem #(parameter FILE = "program.mem") (
    input  [31:0] addr,
    output [31:0] instr
);
    reg [31:0] mem [0:63];
    integer i;

    initial begin
        for (i = 0; i < 64; i = i + 1)
            mem[i] = 32'h00000013;
        $readmemh(FILE, mem);
    end

    assign instr = mem[addr[7:2]];
endmodule