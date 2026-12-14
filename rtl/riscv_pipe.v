`timescale 1ns / 1ps
module riscv_pipe #(parameter FILE = "program.mem") (
    input         clk,
    input         reset,
    output [31:0] dbg
);
    // ---------- pipeline registers (declared first) ----------
    reg  [31:0] pc;
    reg  [31:0] id_pc, id_instr;
    reg  [31:0] ex_pc, ex_rd1, ex_rd2, ex_imm;
    reg  [4:0]  ex_rs1, ex_rs2, ex_rd;
    reg  [2:0]  ex_funct3;
    reg  [3:0]  ex_alu_control;
    reg         ex_RegWrite, ex_MemWrite, ex_MemToReg, ex_ALUSrc;
    reg         ex_Lui, ex_Auipc, ex_link;
    reg         ex_Branch, ex_Jal, ex_Jalr;
    reg         ex_fa_mem, ex_fa_wb, ex_fb_mem, ex_fb_wb;
    reg  [31:0] mem_alu, mem_wdata;
    reg  [4:0]  mem_rd;
    reg  [2:0]  mem_funct3;
    reg         mem_RegWrite, mem_MemWrite, mem_MemToReg;
    reg  [31:0] wb_alu, wb_rdata;
    reg  [4:0]  wb_rd;
    reg         wb_RegWrite, wb_MemToReg;

    wire        take_ex;          // EX decided: redirect the PC
    wire [31:0] ex_target;        // where to go
    wire        stall;

    // ================= WB value =================
    wire [31:0] wb_data = wb_MemToReg ? wb_rdata : wb_alu;

    // ================= IF =================
    wire [31:0] if_instr;
    imem #(.FILE(FILE)) u_imem (.addr(pc), .instr(if_instr));

    always @(posedge clk)
        if (reset)        pc <= 32'b0;
        else if (take_ex) pc <= ex_target;
        else if (!stall)  pc <= pc + 4;
        
    // ---------- IF/ID ----------
    always @(posedge clk)
        if (reset || take_ex)  id_instr <= 32'h00000013;   // bubble (nop)
        else if (!stall)       id_instr <= if_instr;

    always @(posedge clk)
        if (reset)            id_pc <= 0;
        else if (!stall)      id_pc <= pc;

    // ================= ID =================
    wire        RegWrite, MemRead, MemWrite, MemToReg, ALUSrc, Branch;
    wire        Lui, Auipc, Jal, Jalr;
    wire [3:0]  alu_control;
    wire [31:0] imm, rf_rd1, rf_rd2;
    wire [4:0]  id_rs1 = id_instr[19:15];
    wire [4:0]  id_rs2 = id_instr[24:20];

    control u_ctrl (.instr(id_instr), .RegWrite(RegWrite), .MemRead(MemRead),
                    .MemWrite(MemWrite), .MemToReg(MemToReg), .ALUSrc(ALUSrc),
                    .Branch(Branch), .Lui(Lui), .Auipc(Auipc), .Jal(Jal),
                    .Jalr(Jalr), .alu_control(alu_control));
    imm_gen u_imm (.instr(id_instr), .imm(imm));

    regfile u_rf (.clk(clk), .we(wb_RegWrite),
                  .rs1(id_rs1), .rs2(id_rs2),
                  .rd(wb_rd), .wd(wb_data), .rd1(rf_rd1), .rd2(rf_rd2));

    wire [31:0] id_rd1 = (wb_RegWrite && wb_rd != 0 && wb_rd == id_rs1) ? wb_data : rf_rd1;
    wire [31:0] id_rd2 = (wb_RegWrite && wb_rd != 0 && wb_rd == id_rs2) ? wb_data : rf_rd2;
    wire sel_a_mem = ex_RegWrite  && ex_rd  != 0 && ex_rd  == id_rs1;
    wire sel_b_mem = ex_RegWrite  && ex_rd  != 0 && ex_rd  == id_rs2;
    wire sel_a_wb  = mem_RegWrite && mem_rd != 0 && mem_rd == id_rs1;
    wire sel_b_wb  = mem_RegWrite && mem_rd != 0 && mem_rd == id_rs2;

    assign stall = ex_MemToReg && (ex_rd != 0) &&
                   (ex_rd == id_rs1 || ex_rd == id_rs2);

       // ---------- ID/EX ----------
    // A stall or flush clears only the control bits. Data fields always load,
    // because a bubble with every control bit at 0 cannot do anything.
        // ---------- ID/EX ----------
    always @(posedge clk) begin
        if (reset) begin
            ex_pc <= 0; ex_rd1 <= 0; ex_rd2 <= 0; ex_imm <= 0;
            ex_rs1 <= 0; ex_rs2 <= 0; ex_rd <= 0; ex_funct3 <= 0;
            ex_alu_control <= 0; ex_ALUSrc <= 0;
            ex_Lui <= 0; ex_Auipc <= 0; ex_link <= 0;
            ex_RegWrite <= 0; ex_MemWrite <= 0; ex_MemToReg <= 0;
            ex_Branch <= 0; ex_Jal <= 0; ex_Jalr <= 0;
            ex_fa_mem <= 0; ex_fa_wb <= 0; ex_fb_mem <= 0; ex_fb_wb <= 0;
        end else begin
            ex_pc <= id_pc; ex_rd1 <= id_rd1; ex_rd2 <= id_rd2; ex_imm <= imm;
            ex_rs1 <= id_rs1; ex_rs2 <= id_rs2;
            ex_rd <= id_instr[11:7]; ex_funct3 <= id_instr[14:12];
            ex_alu_control <= alu_control; ex_ALUSrc <= ALUSrc;
            ex_Lui <= Lui; ex_Auipc <= Auipc; ex_link <= Jal | Jalr;
            ex_fa_mem <= sel_a_mem; ex_fa_wb <= sel_a_wb;
            ex_fb_mem <= sel_b_mem; ex_fb_wb <= sel_b_wb;
            if (stall || take_ex) begin
                ex_RegWrite <= 0; ex_MemWrite <= 0; ex_MemToReg <= 0;
                ex_Branch <= 0; ex_Jal <= 0; ex_Jalr <= 0;
            end else begin
                ex_RegWrite <= RegWrite; ex_MemWrite <= MemWrite;
                ex_MemToReg <= MemToReg;
                ex_Branch <= Branch; ex_Jal <= Jal; ex_Jalr <= Jalr;
            end
        end
    end

    // ================= EX =================
    reg [31:0] fwd_a, fwd_b;
    always @(*) begin
        fwd_a = ex_rd1;
        fwd_b = ex_rd2;
        if (ex_fa_wb)  fwd_a = wb_data;
        if (ex_fb_wb)  fwd_b = wb_data;
        if (ex_fa_mem) fwd_a = mem_alu;      // newest value wins
        if (ex_fb_mem) fwd_b = mem_alu;
    end

    wire [31:0] alu_a = ex_Auipc ? ex_pc  : fwd_a;
    wire [31:0] alu_b = ex_ALUSrc ? ex_imm : fwd_b;
    wire [31:0] alu_result;
    wire        zero;
    alu u_alu (.a(alu_a), .b(alu_b), .alu_control(ex_alu_control),
               .result(alu_result), .zero(zero));

    wire [31:0] ex_out = ex_link ? (ex_pc + 4) :
                         ex_Lui  ? ex_imm      : alu_result;

        // ---- Branch decision: dedicated comparator (does not use the ALU) ----
    wire eq  = (fwd_a == fwd_b);
    wire lt  = ($signed(fwd_a) < $signed(fwd_b));
    wire ltu = (fwd_a < fwd_b);
    reg  br_cond;
    always @(*) begin
        case (ex_funct3)
            3'b000:  br_cond = eq;      // beq
            3'b001:  br_cond = ~eq;     // bne
            3'b100:  br_cond = lt;      // blt
            3'b101:  br_cond = ~lt;     // bge
            3'b110:  br_cond = ltu;     // bltu
            3'b111:  br_cond = ~ltu;    // bgeu
            default: br_cond = 1'b0;
        endcase
    end
    wire branch_taken = ex_Branch & br_cond;
    assign take_ex   = ex_Jal | ex_Jalr | branch_taken;
    assign ex_target = ex_Jalr ? ((fwd_a + ex_imm) & 32'hFFFFFFFE)
                               : (ex_pc + ex_imm);

    // ---------- EX/MEM ----------
    always @(posedge clk) begin
        if (reset) begin
            mem_alu <= 0; mem_wdata <= 0; mem_rd <= 0; mem_funct3 <= 0;
            mem_RegWrite <= 0; mem_MemWrite <= 0; mem_MemToReg <= 0;
        end else begin
            mem_alu <= ex_out; mem_wdata <= fwd_b; mem_rd <= ex_rd;
            mem_funct3 <= ex_funct3;
            mem_RegWrite <= ex_RegWrite; mem_MemWrite <= ex_MemWrite;
            mem_MemToReg <= ex_MemToReg;
        end
    end

    // ================= MEM =================
    wire [31:0] mem_rdata;
    dmem u_dmem (.clk(clk), .mem_write(mem_MemWrite), .funct3(mem_funct3),
                 .addr(mem_alu), .wdata(mem_wdata), .rdata(mem_rdata));

    // ---------- MEM/WB ----------
    always @(posedge clk) begin
        if (reset) begin
            wb_alu <= 0; wb_rdata <= 0; wb_rd <= 0;
            wb_RegWrite <= 0; wb_MemToReg <= 0;
        end else begin
            wb_alu <= mem_alu; wb_rdata <= mem_rdata; wb_rd <= mem_rd;
            wb_RegWrite <= mem_RegWrite; wb_MemToReg <= mem_MemToReg;
        end
    end

    assign dbg = pc ^ wb_data;
endmodule