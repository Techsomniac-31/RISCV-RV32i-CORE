`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 08.12.2026 13:41:31
// Design Name: 
// Module Name: riscv_core
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module riscv_core (
    input clk,
    input reset
);
    reg  [31:0] pc;
    wire [31:0] instr, rd1, rd2, imm, alu_b, alu_result, mem_rdata, write_data;
    wire        zero;
    wire        RegWrite, MemRead, MemWrite, MemToReg, ALUSrc, Branch;
    wire [3:0]  alu_control;

    // ---- Fetch ----
    imem u_imem (.addr(pc), .instr(instr));

    // ---- Decode ----
    control u_ctrl (.instr(instr), .RegWrite(RegWrite), .MemRead(MemRead),
                    .MemWrite(MemWrite), .MemToReg(MemToReg), .ALUSrc(ALUSrc),
                    .Branch(Branch), .alu_control(alu_control));

    imm_gen u_imm (.instr(instr), .imm(imm));

    regfile u_rf (.clk(clk), .we(RegWrite),
                  .rs1(instr[19:15]), .rs2(instr[24:20]), .rd(instr[11:7]),
                  .wd(write_data), .rd1(rd1), .rd2(rd2));

    // ---- Execute ----
    assign alu_b = ALUSrc ? imm : rd2;                 // mux 1
    alu u_alu (.a(rd1), .b(alu_b), .alu_control(alu_control),
               .result(alu_result), .zero(zero));

    // ---- Memory ----
    dmem u_dmem (.clk(clk), .mem_write(MemWrite), .addr(alu_result),
                 .wdata(rd2), .rdata(mem_rdata));

    // ---- Write back ----
    assign write_data = MemToReg ? mem_rdata : alu_result;   // mux 2

    // ---- Next PC ----
    wire [31:0] pc_next = (Branch & zero) ? (pc + imm) : (pc + 4);  // mux 3

    always @(posedge clk)
        if (reset) pc <= 32'b0;
        else       pc <= pc_next;
endmodule
