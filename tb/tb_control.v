`timescale 1ns/1ps
module tb_control;
    reg  [31:0] instr;
    wire        RegWrite, MemRead, MemWrite, MemToReg, ALUSrc, Branch;
    wire [3:0]  alu_control;
    integer     errors = 0;

    control dut (.instr(instr), .RegWrite(RegWrite), .MemRead(MemRead),
                 .MemWrite(MemWrite), .MemToReg(MemToReg), .ALUSrc(ALUSrc),
                 .Branch(Branch), .alu_control(alu_control));

    // Order: RegWrite MemRead MemWrite MemToReg ALUSrc Branch alu_control(4)
    wire [9:0] outputs = {RegWrite, MemRead, MemWrite, MemToReg, ALUSrc, Branch, alu_control};

    task check(input [9:0] expected, input [127:0] name);
        begin
            #1;
            if (outputs !== expected) begin
                $display("FAIL %0s: got=%b expected=%b", name, outputs, expected);
                errors = errors + 1;
            end else
                $display("PASS %0s", name);
        end
    endtask

    initial begin
        // ---- R-type ----
        instr = 32'h002081B3; check(10'b1_0_0_0_0_0_0000, "add");
        instr = 32'h402081B3; check(10'b1_0_0_0_0_0_0001, "sub");
        instr = 32'h0020F1B3; check(10'b1_0_0_0_0_0_0010, "and");
        instr = 32'h0020E1B3; check(10'b1_0_0_0_0_0_0011, "or");
        instr = 32'h0020C1B3; check(10'b1_0_0_0_0_0_0100, "xor");
        instr = 32'h002091B3; check(10'b1_0_0_0_0_0_0101, "sll");
        instr = 32'h0020D1B3; check(10'b1_0_0_0_0_0_0110, "srl");
        instr = 32'h4020D1B3; check(10'b1_0_0_0_0_0_0111, "sra");
        instr = 32'h0020A1B3; check(10'b1_0_0_0_0_0_1000, "slt");
        instr = 32'h0020B1B3; check(10'b1_0_0_0_0_0_1001, "sltu");

        // ---- I-type ALU ----
        instr = 32'h00A00293; check(10'b1_0_0_0_1_0_0000, "addi");
        instr = 32'h0050C193; check(10'b1_0_0_0_1_0_0100, "xori");
        instr = 32'h0070F193; check(10'b1_0_0_0_1_0_0010, "andi");
        instr = 32'h0050A193; check(10'b1_0_0_0_1_0_1000, "slti");
        instr = 32'h00209193; check(10'b1_0_0_0_1_0_0101, "slli");
        instr = 32'h4020D193; check(10'b1_0_0_0_1_0_0111, "srai");

        // ---- Memory and branch ----
        instr = 32'h00412303; check(10'b1_1_0_1_1_0_0000, "lw");
        instr = 32'h00512423; check(10'b0_0_1_0_1_0_0000, "sw");
        instr = 32'h00208463; check(10'b0_0_0_0_0_1_0001, "beq");

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TESTS FAILED", errors);
        $finish;
    end
endmodule