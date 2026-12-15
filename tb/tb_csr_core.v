`timescale 1ns/1ps
module tb_csr_core;
    reg clk = 0;
    reg reset = 1;
    integer errors = 0;
    wire [31:0] dbg;

    riscv_core #(.FILE("csr_test.mem")) dut (
        .clk(clk),
        .ext_irq(1'b0),
        .reset(reset),
        .dbg(dbg)
    );

    always #5 clk = ~clk;

    task check(input [31:0] got, input [31:0] expected, input [255:0] name);
        begin
            if (got !== expected) begin
                $display("FAIL %0s: got=%h expected=%h", name, got, expected);
                errors = errors + 1;
            end else
                $display("PASS %0s = %h", name, got);
        end
    endtask

    initial begin
        #12 reset = 0;
        #300;

        check(dut.u_rf.regs[1],  32'h40, "x1 = handler address");
        check(dut.u_rf.regs[2],  32'h40, "x2 = mtvec read back");
        check(dut.u_rf.regs[3],  32'd21, "x3 = mscratch after csrrwi 21");
        check(dut.u_rf.regs[4],  32'd31, "x4 = old mscratch (after csrrsi 10)");
        check(dut.u_rf.regs[5],  32'd28, "x5 = mscratch after csrrci 3");
        check(dut.u_rf.regs[6],  32'd1,  "x6 set before ecall");
        check(dut.u_rf.regs[9],  32'd11, "x9 = mcause (ecall)");
        check(dut.u_rf.regs[7],  32'd40, "x7 = mepc + 4 (return address)");
        check(dut.u_rf.regs[8],  32'd7,  "x8: ran after mret");
        check(dut.u_rf.regs[10], 32'h80, "x10 = mstatus (MPIE set after mret)");
        check(dut.u_csr.mepc,    32'd40, "mepc updated by handler");

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TESTS FAILED", errors);
        $finish;
    end
endmodule