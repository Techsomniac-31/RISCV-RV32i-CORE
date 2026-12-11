module riscv_core (
    input         clk,
    input         reset,
    output [31:0] dbg
);
    reg  [31:0] pc;
    wire [31:0] instr, rd1, rd2, imm, alu_a, alu_b, alu_result, mem_rdata, write_data;
    wire        zero;
    wire        RegWrite, MemRead, MemWrite, MemToReg, ALUSrc, Branch;
    wire        Lui, Auipc, Jal, Jalr;
    wire [3:0]  alu_control;

    // ---- Fetch ----
    imem u_imem (.addr(pc), .instr(instr));

    // ---- Decode ----
    control u_ctrl (.instr(instr), .RegWrite(RegWrite), .MemRead(MemRead),
                    .MemWrite(MemWrite), .MemToReg(MemToReg), .ALUSrc(ALUSrc),
                    .Branch(Branch), .Lui(Lui), .Auipc(Auipc), .Jal(Jal),
                    .Jalr(Jalr), .alu_control(alu_control));

    imm_gen u_imm (.instr(instr), .imm(imm));

    regfile u_rf (.clk(clk), .we(RegWrite),
                  .rs1(instr[19:15]), .rs2(instr[24:20]), .rd(instr[11:7]),
                  .wd(write_data), .rd1(rd1), .rd2(rd2));

    // ---- Execute ----
    assign alu_a = Auipc ? pc  : rd1;
    assign alu_b = ALUSrc ? imm : rd2;
    alu u_alu (.a(alu_a), .b(alu_b), .alu_control(alu_control),
               .result(alu_result), .zero(zero));

    // ---- Branch decision (new) ----
    wire [2:0] funct3       = instr[14:12];
    wire       invert       = funct3[0] ^ funct3[2];
    wire       cond         = invert ? ~zero : zero;
    wire       branch_taken = Branch & cond;

    // ---- Memory ----
    dmem u_dmem (.clk(clk), .mem_write(MemWrite), .funct3(funct3),
                 .addr(alu_result), .wdata(rd2), .rdata(mem_rdata));

    // ---- Write back ----
    wire [31:0] pc_plus4 = pc + 4;
    assign write_data = (Jal | Jalr) ? pc_plus4 :
                        Lui          ? imm      :
                        MemToReg     ? mem_rdata :
                                       alu_result;

    // ---- Next PC ----
    wire [31:0] jalr_target = (rd1 + imm) & 32'hFFFFFFFE;
    wire [31:0] pc_next = Jalr                  ? jalr_target :
                          (Jal | branch_taken)  ? (pc + imm)  :
                                                  pc_plus4;

    always @(posedge clk)
        if (reset) pc <= 32'b0;
        else       pc <= pc_next;
    assign dbg = pc ^ write_data ^ mem_rdata;
endmodule