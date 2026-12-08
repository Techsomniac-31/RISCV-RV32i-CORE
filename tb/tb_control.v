`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 08.12.2026 13:27:02
// Design Name: 
// Module Name: tb_control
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


module tb_control;
    reg  [31:0] instr;
    wire        RegWrite, MemRead, MemWrite, MemToReg, ALUSrc, Branch;
    wire [2:0]  alu_control;
    integer     errors = 0;

    control dut (.instr(instr), .RegWrite(RegWrite), .MemRead(MemRead),
                 .MemWrite(MemWrite), .MemToReg(MemToReg), .ALUSrc(ALUSrc),
                 .Branch(Branch), .alu_control(alu_control));

    // Order: RegWrite MemRead MemWrite MemToReg ALUSrc Branch alu_control
    wire [8:0] outputs = {RegWrite, MemRead, MemWrite, MemToReg, ALUSrc, Branch, alu_control};

    task check(input [8:0] expected, input [127:0] name);
        begin
            #1;
            if (outputs !== expected) begin
                $display("FAIL %0s: got=%b expected=%b", name, outputs, expected);
                errors = errors + 1;
            end else
                $display("PASS %0s", name);
        end
    endtask

    initial begin
        instr = 32'h002081B3; check(9'b1_0_0_0_0_0_000, "add");
        instr = 32'h402081B3; check(9'b1_0_0_0_0_0_001, "sub");
        instr = 32'h0020F1B3; check(9'b1_0_0_0_0_0_010, "and");
        instr = 32'h0020E1B3; check(9'b1_0_0_0_0_0_011, "or");
        instr = 32'h00A00293; check(9'b1_0_0_0_1_0_000, "addi");
        instr = 32'h00412303; check(9'b1_1_0_1_1_0_000, "lw");
        instr = 32'h00512423; check(9'b0_0_1_0_1_0_000, "sw");
        instr = 32'h00208463; check(9'b0_0_0_0_0_1_001, "beq");

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TESTS FAILED", errors);
        $finish;
    end
endmodule
