`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 08.12.2026 12:23:25
// Design Name: 
// Module Name: tb_imm_gen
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


module tb_imm_gen;
    reg [31:0] instr;
    wire[31:0] imm;
    integer errors = 0;
    
    imm_gen dut(.instr(instr), .imm(imm));
    
    task check(input[31:0] expected, input[127:0]name);
        begin
            #1;
            if(imm !== expected)begin
                $display("FAIL %0s: got=%h expected=%h",name,imm,expected);
                errors=errors+1;
            end else
                $display("PASS %0s: imm=%h",name,imm);
        end
    endtask
    
    initial begin
        instr = 32'h00A00293;check(32'd10, "addi x5,x0,10");
        instr = 32'hFFE08093; check(32'hFFFFFFFE, "addi x1,x1,-2");
        instr = 32'h00512423; check(32'd8, "sw x5,8(x2)");
        instr = 32'h00208463; check(32'd8, "beq x1,x2,+8");
        instr = 32'hFE000EE3; check(32'hFFFFFFFC, "beq x0, x0, -4");
        
        if(errors==0) $display("ALL TESTS PASSED");
        else $display("%0d TESTS FAILED", errors);
        $finish;
    end
endmodule
