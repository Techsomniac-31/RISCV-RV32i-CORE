`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 07.12.2026 18:34:22
// Design Name: 
// Module Name: tb_alu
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


module tb_alu;
    reg [31:0] a,b;
    reg [2:0] ctrl;
    wire [31:0] result;
    wire zero;
    integer errors = 0;
    
    //connecting the DUT
    alu dut (.a(a), .b(b), .alu_control(ctrl), .result(result), .zero(zero));
    
    //wait briefly, then compare result with the expected value
    task check(input [31:0] expected);
        begin
            #1;
            if (result !== expected) begin
                $display("FAIL: a=%0d b=%0d ctrl=%b got=%0d expected=%0d",
                a, b, ctrl, result, expected);
                errors = errors+1;
            end else
                $display("PASS: ctrl=%b result=%0d",ctrl, result);
        end
    endtask
    
    initial begin
        $dumpfile("alu.vcd"); //waveform file to GTKMWave
        $dumpvars(0,tb_alu);
        
        a=10; b=4;
        ctrl = 3'b000; check(14); //add
        ctrl = 3'b001; check(6); //subtract
        ctrl = 3'b010; check(0); //&
        ctrl = 3'b011; check(14); //|
        
        a=5; b=5; ctrl=3'b001; check(0); //equal, so zero flag
        if(zero != 1'b1) begin
            $display("FAIL: zero flag not set");
            errors = errors+1;
        end
        // Corner cases
        a = 0;           b = 0;           ctrl = 3'b000; check(0);            // 0 + 0
        a = 32'hFFFFFFFF; b = 1;          ctrl = 3'b000; check(0);            // overflow wraps to 0
        a = 0;           b = 1;           ctrl = 3'b001; check(32'hFFFFFFFF); // 0 - 1 = -1
        a = 32'hFFFFFFFF; b = 32'hFFFFFFFF; ctrl = 3'b010; check(32'hFFFFFFFF); // AND of all 1s
        
        if(errors==0) $display("ALL TESTS PASSED");
        else $display("%0d TESTS FAILED",errors);
        $finish;
    end
        
        
endmodule
