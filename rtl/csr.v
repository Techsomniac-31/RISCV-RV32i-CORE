`timescale 1ns / 1ps
// CSR file: machine-mode CSRs, trap entry, and mret.
module csr (
    input         clk,
    input         reset,
    // CSR instruction access
    input  [1:0]  csr_op,      // 00 none, 01 write, 10 set bits, 11 clear bits
    input  [11:0] csr_addr,
    input  [31:0] csr_wval,    // rs1 value or the 5-bit immediate
    output reg [31:0] csr_rdata,
    // trap interface
    input         trap_enter,  // take an interrupt or exception now
    input  [31:0] trap_pc,     // PC to save in mepc
    input  [31:0] trap_cause,  // value for mcause
    input         mret,        // executing mret
    input         ext_irq,     // external interrupt line
    output [31:0] mtvec_o,
    output [31:0] mepc_o,
    output        irq_pending  // interrupt is both asserted and enabled
);
    reg        mstatus_mie, mstatus_mpie, mie_meie;
    reg [31:0] mtvec, mepc, mcause, mscratch;

    wire [31:0] mstatus = {24'b0, mstatus_mpie, 3'b0, mstatus_mie, 3'b0};
    wire [31:0] mie     = {20'b0, mie_meie, 11'b0};
    wire [31:0] mip     = {20'b0, ext_irq, 11'b0};

    assign mtvec_o     = mtvec;
    assign mepc_o      = mepc;
    assign irq_pending = mstatus_mie & mie_meie & ext_irq;

    // Read (combinational)
    always @(*) begin
        case (csr_addr)
            12'h300: csr_rdata = mstatus;
            12'h304: csr_rdata = mie;
            12'h305: csr_rdata = mtvec;
            12'h340: csr_rdata = mscratch;
            12'h341: csr_rdata = mepc;
            12'h342: csr_rdata = mcause;
            12'h344: csr_rdata = mip;
            default: csr_rdata = 32'b0;
        endcase
    end

    // New value for write, set, or clear
    wire [31:0] new_val = (csr_op == 2'b01) ? csr_wval :
                          (csr_op == 2'b10) ? (csr_rdata |  csr_wval) :
                                              (csr_rdata & ~csr_wval);

    // Write (clocked). Trap entry and mret take priority over a CSR write.
    always @(posedge clk) begin
        if (reset) begin
            mstatus_mie <= 0; mstatus_mpie <= 0; mie_meie <= 0;
            mtvec <= 0; mepc <= 0; mcause <= 0; mscratch <= 0;
        end else if (trap_enter) begin
            mepc         <= trap_pc;
            mcause       <= trap_cause;
            mstatus_mpie <= mstatus_mie;     // remember the old enable
            mstatus_mie  <= 1'b0;            // no nested interrupts
        end else if (mret) begin
            mstatus_mie  <= mstatus_mpie;    // restore the enable
            mstatus_mpie <= 1'b1;
        end else if (csr_op != 2'b00) begin
            case (csr_addr)
                12'h300: begin mstatus_mie <= new_val[3]; mstatus_mpie <= new_val[7]; end
                12'h304: mie_meie  <= new_val[11];
                12'h305: mtvec     <= {new_val[31:2], 2'b00};
                12'h340: mscratch  <= new_val;
                12'h341: mepc      <= {new_val[31:1], 1'b0};
                12'h342: mcause    <= new_val;
                default: ;                  // mip is read-only, others ignored
            endcase
        end
    end
endmodule