`timescale 1ns / 1ps
module riscv_core #(parameter FILE = "program.mem") (
    input         clk,
    input         reset,
    input         ext_irq,        // external interrupt line (level)
    output [31:0] dbg
);
    reg  [31:0] pc;
    wire [31:0] instr, rd1, rd2, imm, alu_a, alu_b, alu_result, mem_rdata, write_data;
    wire        zero;
    wire        RegWrite, MemRead, MemWrite, MemToReg, ALUSrc, Branch;
    wire        Lui, Auipc, Jal, Jalr, Csr, Mret, Ecall;
    wire [3:0]  alu_control;

    // ---- Fetch ----
    imem #(.FILE(FILE)) u_imem (.addr(pc), .instr(instr));

    // ---- Decode ----
    control u_ctrl (.instr(instr), .RegWrite(RegWrite), .MemRead(MemRead),
                    .MemWrite(MemWrite), .MemToReg(MemToReg), .ALUSrc(ALUSrc),
                    .Branch(Branch), .Lui(Lui), .Auipc(Auipc), .Jal(Jal),
                    .Jalr(Jalr), .Csr(Csr), .Mret(Mret), .Ecall(Ecall),
                    .alu_control(alu_control));

    imm_gen u_imm (.instr(instr), .imm(imm));

    // ---- Interrupt: the current instruction is suppressed ----
    wire        irq_pending;
    wire        take_irq = irq_pending;

    regfile u_rf (.clk(clk), .we(RegWrite & ~take_irq),
                  .rs1(instr[19:15]), .rs2(instr[24:20]), .rd(instr[11:7]),
                  .wd(write_data), .rd1(rd1), .rd2(rd2));

    // ---- CSR unit ----
    wire [2:0]  funct3 = instr[14:12];
    wire [31:0] csr_rdata, mtvec_o, mepc_o;
    wire [1:0]  csr_op   = (Csr & ~take_irq) ? funct3[1:0] : 2'b00;
    wire [31:0] csr_wval = funct3[2] ? {27'b0, instr[19:15]} : rd1;

    csr u_csr (.clk(clk), .reset(reset),
               .csr_op(csr_op), .csr_addr(instr[31:20]),
               .csr_wval(csr_wval), .csr_rdata(csr_rdata),
               .trap_enter(take_irq | Ecall), .trap_pc(pc),
               .trap_cause(take_irq ? 32'h8000000B : 32'd11),
               .mret(Mret & ~take_irq), .ext_irq(ext_irq),
               .mtvec_o(mtvec_o), .mepc_o(mepc_o), .irq_pending(irq_pending));

    // ---- Execute ----
    assign alu_a = Auipc ? pc  : rd1;
    assign alu_b = ALUSrc ? imm : rd2;
    alu u_alu (.a(alu_a), .b(alu_b), .alu_control(alu_control),
               .result(alu_result), .zero(zero));

    // ---- Branch decision ----
    wire invert       = funct3[0] ^ funct3[2];
    wire cond         = invert ? ~zero : zero;
    wire branch_taken = Branch & cond;

    // ---- Memory ----
    dmem u_dmem (.clk(clk), .mem_write(MemWrite & ~take_irq), .funct3(funct3),
                 .addr(alu_result), .wdata(rd2), .rdata(mem_rdata));

    // ---- Write back ----
    wire [31:0] pc_plus4 = pc + 4;
    assign write_data = (Jal | Jalr) ? pc_plus4  :
                        Csr          ? csr_rdata :
                        Lui          ? imm       :
                        MemToReg     ? mem_rdata :
                                       alu_result;

    // ---- Next PC (an interrupt or ecall goes to the handler) ----
    wire [31:0] jalr_target = (rd1 + imm) & 32'hFFFFFFFE;
    wire [31:0] pc_next = (take_irq | Ecall)    ? mtvec_o     :
                          Mret                  ? mepc_o      :
                          Jalr                  ? jalr_target :
                          (Jal | branch_taken)  ? (pc + imm)  :
                                                  pc_plus4;

    always @(posedge clk)
        if (reset) pc <= 32'b0;
        else       pc <= pc_next;

    assign dbg = pc ^ write_data ^ mem_rdata;
endmodule