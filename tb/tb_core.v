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
        #400;                   // let the program finish

        check(dut.u_rf.regs[1], 5, "x1");
        check(dut.u_rf.regs[2], 3, "x2");
        check(dut.u_rf.regs[3], 8, "x3");
        check(dut.u_rf.regs[4], 8, "x4 (loaded back)");
        check(dut.u_rf.regs[5], 0, "x5 (skipped by beq)");
        check(dut.u_rf.regs[6], 1, "x6");
        check(dut.u_dmem.mem[0], 8, "memory[0]");
        check(dut.u_rf.regs[7],  32'h12345000, "x7 (lui)");
        check(dut.u_rf.regs[8],  32'd4132,     "x8 (auipc = 36+4096)");
        check(dut.u_rf.regs[9],  32'd44,       "x9 (jal return addr)");
        check(dut.u_rf.regs[10], 32'd0,        "x10 (skipped by jal)");
        check(dut.u_rf.regs[11], 32'd1,        "x11");
        check(dut.u_rf.regs[12], 32'd56,       "x12 (jalr return addr)");
        check(dut.u_rf.regs[14], 32'd0,        "x14 (skipped by jalr)");
        check(dut.u_rf.regs[15], 32'd7,        "x15");        
        check(dut.u_rf.regs[16], 32'hFFFFFFFF, "x16 = -1");

        check(dut.u_rf.regs[17], 0, "beq taken");
        check(dut.u_rf.regs[18], 0, "bne taken");
        check(dut.u_rf.regs[19], 0, "blt taken");
        check(dut.u_rf.regs[20], 0, "bge taken");
        check(dut.u_rf.regs[21], 0, "bltu taken");
        check(dut.u_rf.regs[22], 0, "bgeu taken");

        check(dut.u_rf.regs[23], 1, "beq not taken");
        check(dut.u_rf.regs[24], 1, "bne not taken");
        check(dut.u_rf.regs[25], 1, "blt not taken");
        check(dut.u_rf.regs[26], 1, "bge not taken");
        check(dut.u_rf.regs[27], 1, "bltu not taken");
        check(dut.u_rf.regs[28], 1, "bgeu not taken");

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TESTS FAILED", errors);
        $finish;
    end
endmodule
