`timescale 1ns/1ps
module tb_pipe;
    reg clk = 0;
    reg reset = 1;
    integer errors = 0;
    wire [31:0] dbg;

    riscv_pipe #(.FILE("pipe_test.mem")) dut (.clk(clk), .reset(reset), .dbg(dbg));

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
        #300;
        check(dut.u_rf.regs[1], 5,           "x1");
        check(dut.u_rf.regs[2], 3,           "x2");
        check(dut.u_rf.regs[3], 8,           "x3 = x1 + x2");
        check(dut.u_dmem.mem[0], 8,          "memory[0]");
        check(dut.u_rf.regs[4], 8,           "x4 loaded back");
        check(dut.u_rf.regs[7], 32'h12345000, "x7 lui");

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TESTS FAILED", errors);
        $finish;
    end
endmodule