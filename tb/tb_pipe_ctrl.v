`timescale 1ns/1ps
module tb_pipe_ctrl;
    reg clk = 0;
    reg reset = 1;
    integer errors = 0;
    wire [31:0] dbg;

    riscv_pipe #(.FILE("pipe_ctrl.mem")) dut (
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
        #500;

        check(dut.u_rf.regs[1],  5,  "x1");
        check(dut.u_rf.regs[2],  3,  "x2");
        check(dut.u_rf.regs[17], 0,  "beq taken: wrong path flushed");
        check(dut.u_rf.regs[18], 0,  "bne taken: wrong path flushed");
        check(dut.u_rf.regs[9],  28, "jal return address");
        check(dut.u_rf.regs[10], 0,  "jal: wrong path flushed");
        check(dut.u_rf.regs[11], 1,  "jal target reached");
        check(dut.u_rf.regs[23], 1,  "beq NOT taken: next instruction ran");
        check(dut.u_rf.regs[12], 48, "jalr return address");
        check(dut.u_rf.regs[14], 0,  "jalr: wrong path flushed");
        check(dut.u_rf.regs[15], 7,  "jalr target reached");
        check(dut.u_rf.regs[3],  4,  "x3");
        check(dut.u_rf.regs[4],  4,  "x4");
        check(dut.u_rf.regs[19], 0,  "branch with forwarded operands: flushed");
        check(dut.u_rf.regs[20], 1,  "branch with forwarded operands: target reached");

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TESTS FAILED", errors);
        $finish;
    end
endmodule