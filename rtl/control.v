`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 08.12.2026 13:05:38
// Design Name: 
// Module Name: control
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

//INPUTS: the instruction(we use opcode, funct3, and bit30)
//OUTPUTS: RegWrite, MemRead, MemWrite, MemToReg, ALUSrc, Branch, alu_control
// Control unit: decodes the instruction and sets all control signals.
module control (
    input      [31:0] instr,
    output reg        RegWrite,
    output reg        MemRead,
    output reg        MemWrite,
    output reg        MemToReg,
    output reg        ALUSrc,
    output reg        Branch,
    output reg        Lui,
    output reg        Auipc,
    output reg        Jal,
    output reg        Jalr,
    output reg        Csr,
    output reg        Mret,
    output reg        Ecall,
    output reg [3:0]  alu_control      // widened to 4 bits
);

    wire [6:0] opcode = instr[6:0];
    wire [2:0] funct3 = instr[14:12];
    wire       bit30  = instr[30];

    // ALU operation chosen from funct3 (shared by R-type and I-type)
    reg [3:0] alu_from_f3;
    always @(*) begin
        case (funct3)
            3'b000:  alu_from_f3 = bit30 ? 4'b0001 : 4'b0000;  // sub : add
            3'b001:  alu_from_f3 = 4'b0101;                    // sll
            3'b010:  alu_from_f3 = 4'b1000;                    // slt
            3'b011:  alu_from_f3 = 4'b1001;                    // sltu
            3'b100:  alu_from_f3 = 4'b0100;                    // xor
            3'b101:  alu_from_f3 = bit30 ? 4'b0111 : 4'b0110;  // sra : srl
            3'b110:  alu_from_f3 = 4'b0011;                    // or
            3'b111:  alu_from_f3 = 4'b0010;                    // and
            default: alu_from_f3 = 4'b0000;
        endcase
    end

    always @(*) begin
        // Defaults: every output gets a value in every case (no latches)
        RegWrite = 0; MemRead = 0; MemWrite = 0;
        MemToReg = 0; ALUSrc = 0;  Branch = 0;
        Lui = 0; Auipc = 0; Jal = 0; Jalr = 0;
        Csr = 0; Mret = 0; Ecall = 0;
        alu_control = 4'b0000;

        case (opcode)
            7'b0110011: begin                      // R-type
                RegWrite    = 1;
                alu_control = alu_from_f3;
            end

            7'b0010011: begin                      // I-type ALU
                RegWrite    = 1;
                ALUSrc      = 1;
                // addi always adds: bit 30 is part of the immediate there
                alu_control = (funct3 == 3'b000) ? 4'b0000 : alu_from_f3;
            end

            7'b0000011: begin                      // lw
                RegWrite = 1; MemRead = 1; MemToReg = 1; ALUSrc = 1;
            end

            7'b0100011: begin                      // sw
                MemWrite = 1; ALUSrc = 1;
            end
            7'b1100011: begin                      // all branches
                Branch = 1;
                case (funct3[2:1])
                    2'b00:   alu_control = 4'b0001;   // beq, bne: subtract
                    2'b10:   alu_control = 4'b1000;   // blt, bge: slt
                    2'b11:   alu_control = 4'b1001;   // bltu, bgeu: sltu
                    default: alu_control = 4'b0001;
                endcase
            end
            7'b0110111: begin RegWrite = 1; Lui = 1; end               // lui
            7'b0010111: begin RegWrite = 1; Auipc = 1; ALUSrc = 1; end // auipc
            7'b1101111: begin RegWrite = 1; Jal = 1; end               // jal
            7'b1100111: begin RegWrite = 1; Jalr = 1; end              // jalr
            7'b1110011: begin                      // SYSTEM
                if (funct3 == 3'b000) begin
                    if (instr[31:20] == 12'h302)      Mret  = 1;   // mret
                    else if (instr[31:20] == 12'h000) Ecall = 1;   // ecall
                end else begin
                    Csr = 1; RegWrite = 1;         // csr instruction: rd gets the old value
                end
            end
            7'b0001011: begin                      // custom-0: sadd
                RegWrite = 1;
                alu_control = 4'b1010;
            end

            default: ;
        endcase
    end

endmodule
