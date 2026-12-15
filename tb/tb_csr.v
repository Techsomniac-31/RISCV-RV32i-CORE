`timescale 1ns/1ps
module tb_csr;
    reg         clk = 0, reset = 1;
    reg  [1:0]  csr_op = 0;
    reg  [11:0] csr_addr = 0;
    reg  [31:0] csr_wval = 0;
    wire [31:0] csr_rdata;
    reg         trap_enter = 0, mret = 0, ext_irq = 0;
    reg  [31:0] trap_pc = 0, trap_cause = 0;
    wire [31:0] mtvec_o, mepc_o;
    wire        irq_pending;
    integer     errors = 0;

    csr dut (.clk(clk), .reset(reset), .csr_op(csr_op), .csr_addr(csr_addr),
             .csr_wval(csr_wval), .csr_rdata(csr_rdata),
             .trap_enter(trap_enter), .trap_pc(trap_pc), .trap_cause(trap_cause),
             .mret(mret), .ext_irq(ext_irq),
             .mtvec_o(mtvec_o), .mepc_o(mepc_o), .irq_pending(irq_pending));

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

    // Perform one CSR operation on the next clock edge. The address stays
    // selected afterwards, so csr_rdata then shows the new value.
    task csr_do(input [1:0] op, input [11:0] addr, input [31:0] val);
        begin
            csr_op = op; csr_addr = addr; csr_wval = val;
            @(posedge clk); #1;
            csr_op = 0;
        end
    endtask

    task csr_read(input [11:0] addr);
        begin
            csr_addr = addr; #1;
        end
    endtask

    initial begin
        #12 reset = 0;

        csr_read(12'h300);
        check(csr_rdata, 32'h0, "mstatus after reset");

        csr_do(2'b01, 12'h305, 32'h100);
        check(csr_rdata, 32'h100, "mtvec write");
        csr_do(2'b01, 12'h305, 32'h103);
        check(csr_rdata, 32'h100, "mtvec low bits forced 0");

        csr_do(2'b01, 12'h340, 32'hAAAA5555);
        check(csr_rdata, 32'hAAAA5555, "mscratch write");
        csr_do(2'b10, 12'h340, 32'h0000FFFF);
        check(csr_rdata, 32'hAAAAFFFF, "csr set bits");
        csr_do(2'b11, 12'h340, 32'hFF00FF00);
        check(csr_rdata, 32'h00AA00FF, "csr clear bits");

        csr_do(2'b01, 12'h341, 32'h45);
        check(csr_rdata, 32'h44, "mepc bit 0 forced 0");

        ext_irq = 1; #1;
        check(irq_pending, 0, "no irq: both enables off");
        csr_read(12'h344);
        check(csr_rdata, 32'h800, "mip shows the pending line");

        csr_do(2'b01, 12'h304, 32'h800);
        check(irq_pending, 0, "no irq: mstatus.MIE still off");
        csr_do(2'b01, 12'h300, 32'h8);
        check(irq_pending, 1, "irq pending when all three are on");
        ext_irq = 0; #1;
        check(irq_pending, 0, "no irq when the line is low");
        ext_irq = 1; #1;

        trap_pc = 32'h1234; trap_cause = 32'h8000000B; trap_enter = 1;
        @(posedge clk); #1; trap_enter = 0;
        csr_read(12'h341);
        check(csr_rdata, 32'h1234, "mepc saved");
        csr_read(12'h342);
        check(csr_rdata, 32'h8000000B, "mcause saved");
        csr_read(12'h300);
        check(csr_rdata, 32'h80, "mstatus: MIE cleared, MPIE set");
        check(irq_pending, 0, "irq masked inside the handler");

        mret = 1;
        @(posedge clk); #1; mret = 0;
        csr_read(12'h300);
        check(csr_rdata, 32'h88, "mret restores MIE");
        check(irq_pending, 1, "irq enabled again after mret");

        csr_read(12'h7C0);
        check(csr_rdata, 32'h0, "unknown csr reads 0");

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TESTS FAILED", errors);
        $finish;
    end
endmodule