`timescale 1ns/1ps
module tb_compare;
    reg clk = 0;
    reg reset = 1;
    integer errors = 0;
    integer i;
    integer t_sc = 0, t_pp = 0;
    wire [31:0] dbg_sc, dbg_pp;

    riscv_core sc (.clk(clk),.ext_irq(1'b0), .reset(reset), .dbg(dbg_sc));
    riscv_pipe #(.FILE("program.mem")) pp (.clk(clk), .reset(reset), .dbg(dbg_pp));

    always #5 clk = ~clk;

    // Record when each core first fetches the end loop (address 232)
    always @(posedge clk) begin
        if (t_sc == 0 && sc.pc == 232) t_sc = $time;
        if (t_pp == 0 && pp.pc == 232) t_pp = $time;
    end

    initial begin
        #12 reset = 0;
        #1200;

        for (i = 0; i < 32; i = i + 1)
            if (sc.u_rf.regs[i] !== pp.u_rf.regs[i]) begin
                $display("MISMATCH x%0d: single=%h pipe=%h",
                         i, sc.u_rf.regs[i], pp.u_rf.regs[i]);
                errors = errors + 1;
            end

        for (i = 0; i < 64; i = i + 1)
            if (sc.u_dmem.mem[i] !== pp.u_dmem.mem[i]) begin
                $display("MISMATCH mem[%0d]: single=%h pipe=%h",
                         i, sc.u_dmem.mem[i], pp.u_dmem.mem[i]);
                errors = errors + 1;
            end

        $display("Single-cycle reached the end loop after about %0d cycles", (t_sc - 12) / 10);
        $display("Pipeline reached the end loop after about %0d cycles",     (t_pp - 12) / 10);

        if (errors == 0) $display("ALL 32 REGISTERS AND 64 MEMORY WORDS MATCH");
        else             $display("%0d MISMATCHES", errors);
        $finish;
    end
endmodule