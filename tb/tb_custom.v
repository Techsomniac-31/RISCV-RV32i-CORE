`timescale 1ns/1ps
module tb_custom;
    reg clk = 0;
    reg reset = 1;
    integer errors = 0;
    wire [31:0] dbg_sc, dbg_pp;

    riscv_core #(.FILE("custom_test.mem")) sc (
        .clk(clk), .reset(reset), .ext_irq(1'b0), .dbg(dbg_sc)
    );
    riscv_pipe #(.FILE("custom_test.mem")) pp (
        .clk(clk), .reset(reset), .dbg(dbg_pp)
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

        check(sc.u_rf.regs[3], 32'd200,      "single: sadd no overflow");
        check(sc.u_rf.regs[5], 32'h7FFFFFFF, "single: sadd clamps high");
        check(sc.u_rf.regs[6], 32'h80000000, "single: sadd clamps low");
        check(sc.u_rf.regs[8], 32'hFFFFFF38, "single: sadd negative, no overflow");

        check(pp.u_rf.regs[3], 32'd200,      "pipeline: sadd no overflow");
        check(pp.u_rf.regs[5], 32'h7FFFFFFF, "pipeline: sadd clamps high");
        check(pp.u_rf.regs[6], 32'h80000000, "pipeline: sadd clamps low");
        check(pp.u_rf.regs[8], 32'hFFFFFF38, "pipeline: sadd negative, no overflow");

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TESTS FAILED", errors);
        $finish;
    end
endmodule