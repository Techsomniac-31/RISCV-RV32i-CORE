`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 08.12.2026 13:42:18
// Design Name: 
// Module Name: tb_core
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

module tb_core;
    reg clk = 0;
    reg reset = 1;
    integer errors = 0;

    riscv_core dut (.clk(clk), .reset(reset));

    always #5 clk = ~clk;

    task check(input [31:0] got, input [31:0] expected, input [127:0] name);
        begin
            if (got !== expected) begin
                $display("FAIL %0s: got=%0d expected=%0d", name, got, expected);
                errors = errors + 1;
            end else
                $display("PASS %0s = %0d", name, got);
        end
    endtask

    initial begin
        $dumpfile("core.vcd");
        $dumpvars(0, tb_core);

        #12 reset = 0;          // release reset between clock edges
        #100;                   // let the program finish

        check(dut.u_rf.regs[1], 5, "x1");
        check(dut.u_rf.regs[2], 3, "x2");
        check(dut.u_rf.regs[3], 8, "x3");
        check(dut.u_rf.regs[4], 8, "x4 (loaded back)");
        check(dut.u_rf.regs[5], 0, "x5 (skipped by beq)");
        check(dut.u_rf.regs[6], 1, "x6");
        check(dut.u_dmem.mem[0], 8, "memory[0]");

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TESTS FAILED", errors);
        $finish;
    end
endmodule
