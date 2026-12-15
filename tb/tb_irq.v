`timescale 1ns/1ps
module tb_irq;
    reg clk = 0;
    reg reset = 1;
    reg ext_irq = 0;
    integer errors = 0;
    reg [31:0] x3_a, x3_b;
    wire [31:0] dbg;

    riscv_core #(.FILE("irq_test.mem")) dut (
        .clk(clk),
        .reset(reset),
        .ext_irq(ext_irq),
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

    // Assert the line, wait until the trap is taken (pc = handler), then keep
    // the line high for 2.5 more cycles while the handler runs, then drop it.
    task pulse_irq;
        begin
            ext_irq = 1;
            wait (dut.pc == 32'h40);
            #25;
            ext_irq = 0;
        end
    endtask

    initial begin
        #12 reset = 0;
        wait (dut.pc >= 32'd24);      // setup done, main loop running
        #35;

        // ---- first interrupt ----
        pulse_irq;
        #40;
        check(dut.u_rf.regs[5], 32'h8000000B, "mcause = machine external interrupt");
        check((dut.u_rf.regs[7] == 24) || (dut.u_rf.regs[7] == 28), 1,
              "mepc points into the main loop");
        check(dut.u_rf.regs[4], 1, "handler ran once (masked while inside)");
        check(dut.u_csr.mstatus_mie, 1, "mret re-enabled interrupts");
        x3_a = dut.u_rf.regs[3];
        #100;
        x3_b = dut.u_rf.regs[3];
        check(x3_b > x3_a, 1, "main loop resumed after mret");

        // ---- second interrupt ----
        pulse_irq;
        #40;
        check(dut.u_rf.regs[4], 2, "second interrupt taken");
        #100;
        check(dut.u_rf.regs[4], 2, "no interrupt while the line is low");

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TESTS FAILED", errors);
        $finish;
    end
endmodule