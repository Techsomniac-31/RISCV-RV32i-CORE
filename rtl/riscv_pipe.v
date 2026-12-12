`timescale 1ns / 1ps
module riscv_pipe #(parameter FILE = "program.mem") (
    input         clk,
    input         reset,
    output [31:0] dbg
);
    // ================= IF =================
    reg  [31:0] pc;
    wire [31:0] if_instr;
    imem #(.FILE(FILE)) u_imem (.addr(pc), .instr(if_instr));

    always @(posedge clk)
        if (reset) pc <= 32'b0;
        else       pc <= pc + 4;

    // ---------- IF/ID ----------
    reg [31:0] id_pc, id_instr;
    always @(posedge clk)
        if (reset) begin id_pc <= 0; id_instr <= 32'h00000013; end
        else       begin id_pc <= pc; id_instr <= if_instr; end

    // ================= ID =================
    wire        RegWrite, MemRead, MemWrite, MemToReg, ALUSrc, Branch;
    wire        Lui, Auipc, Jal, Jalr;
    wire [3:0]  alu_control;
    wire [31:0] imm, rd1, rd2;

    control u_ctrl (.instr(id_instr), .RegWrite(RegWrite), .MemRead(MemRead),
                    .MemWrite(MemWrite), .MemToReg(MemToReg), .ALUSrc(ALUSrc),
                    .Branch(Branch), .Lui(Lui), .Auipc(Auipc), .Jal(Jal),
                    .Jalr(Jalr), .alu_control(alu_control));
    imm_gen u_imm (.instr(id_instr), .imm(imm));

    // write port is driven from the WB stage (below)
    wire        wb_we;
    wire [4:0]  wb_rd_w;
    wire [31:0] wb_data;
    regfile u_rf (.clk(clk), .we(wb_we),
                  .rs1(id_instr[19:15]), .rs2(id_instr[24:20]),
                  .rd(wb_rd_w), .wd(wb_data), .rd1(rd1), .rd2(rd2));

    // ---------- ID/EX ----------
    reg [31:0] ex_pc, ex_rd1, ex_rd2, ex_imm;
    reg [4:0]  ex_rd;
    reg [2:0]  ex_funct3;
    reg [3:0]  ex_alu_control;
    reg        ex_RegWrite, ex_MemWrite, ex_MemToReg, ex_ALUSrc;
    reg        ex_Lui, ex_Auipc, ex_link;
    always @(posedge clk) begin
        if (reset) begin
            ex_pc <= 0; ex_rd1 <= 0; ex_rd2 <= 0; ex_imm <= 0;
            ex_rd <= 0; ex_funct3 <= 0; ex_alu_control <= 0;
            ex_RegWrite <= 0; ex_MemWrite <= 0; ex_MemToReg <= 0;
            ex_ALUSrc <= 0; ex_Lui <= 0; ex_Auipc <= 0; ex_link <= 0;
        end else begin
            ex_pc <= id_pc; ex_rd1 <= rd1; ex_rd2 <= rd2; ex_imm <= imm;
            ex_rd <= id_instr[11:7]; ex_funct3 <= id_instr[14:12];
            ex_alu_control <= alu_control;
            ex_RegWrite <= RegWrite; ex_MemWrite <= MemWrite;
            ex_MemToReg <= MemToReg; ex_ALUSrc <= ALUSrc;
            ex_Lui <= Lui; ex_Auipc <= Auipc; ex_link <= Jal | Jalr;
        end
    end

    // ================= EX =================
    wire [31:0] alu_a = ex_Auipc ? ex_pc  : ex_rd1;
    wire [31:0] alu_b = ex_ALUSrc ? ex_imm : ex_rd2;
    wire [31:0] alu_result;
    wire        zero;
    alu u_alu (.a(alu_a), .b(alu_b), .alu_control(ex_alu_control),
               .result(alu_result), .zero(zero));

    wire [31:0] ex_out = ex_link ? (ex_pc + 4) :
                         ex_Lui  ? ex_imm      : alu_result;

    // ---------- EX/MEM ----------
    reg [31:0] mem_alu, mem_wdata;
    reg [4:0]  mem_rd;
    reg [2:0]  mem_funct3;
    reg        mem_RegWrite, mem_MemWrite, mem_MemToReg;
    always @(posedge clk) begin
        if (reset) begin
            mem_alu <= 0; mem_wdata <= 0; mem_rd <= 0; mem_funct3 <= 0;
            mem_RegWrite <= 0; mem_MemWrite <= 0; mem_MemToReg <= 0;
        end else begin
            mem_alu <= ex_out; mem_wdata <= ex_rd2; mem_rd <= ex_rd;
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
    reg [31:0] wb_alu, wb_rdata;
    reg [4:0]  wb_rd;
    reg        wb_RegWrite, wb_MemToReg;
    always @(posedge clk) begin
        if (reset) begin
            wb_alu <= 0; wb_rdata <= 0; wb_rd <= 0;
            wb_RegWrite <= 0; wb_MemToReg <= 0;
        end else begin
            wb_alu <= mem_alu; wb_rdata <= mem_rdata; wb_rd <= mem_rd;
            wb_RegWrite <= mem_RegWrite; wb_MemToReg <= mem_MemToReg;
        end
    end

    // ================= WB =================
    assign wb_data = wb_MemToReg ? wb_rdata : wb_alu;
    assign wb_we   = wb_RegWrite;
    assign wb_rd_w = wb_rd;

    assign dbg = pc ^ wb_data;
endmodule