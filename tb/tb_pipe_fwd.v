`timescale 1ns/1ps
module tb_pipe_fwd;
    reg clk = 0;
    reg reset = 1;
    integer errors = 0;
    wire [31:0] dbg;

    riscv_pipe #(.FILE("pipe_fwd.mem")) dut (
        .clk(clk),
        .reset(reset),
        .dbg(dbg)
    );

    always #5 clk = ~clk;

    task check(input [31:0] got, input [31:0] expected, input [255:0] name);
        begin
            if (got !== expected) begin
                $display("FAIL %0s: got=%0d expected=%0d", name, got, expected);
                errors = errors + 1;
            end else
                $display("PASS %0s = %0d", name, got);
        end
    endtask

    initial begin
        #12 reset = 0;
        #200;

        check(dut.u_rf.regs[1],  5, "x1");
        check(dut.u_rf.regs[2],  3, "x2");
        check(dut.u_rf.regs[3],  8, "x3 = x1 + x2 (forward)");
        check(dut.u_rf.regs[4],  3, "x4 = x3 - x1 (forward + bypass)");
        check(dut.u_dmem.mem[0], 3, "memory[0] (store forward)");
        check(dut.u_rf.regs[5],  3, "x5 loaded back");
        check(dut.u_rf.regs[6],  6, "x6 = x5 + x5 (load-use stall)");
        check(dut.u_rf.regs[7],  3, "x7 chain of forwards");

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TESTS FAILED", errors);
        $finish;
    end
endmodule