`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 08.12.2026 00:06:14
// Design Name: 
// Module Name: tb_regfile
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


module tb_regfile;
    reg clk = 0;
    reg we;
    reg [4:0] rs1,rs2,rd;
    reg[31:0]wd;
    wire[31:0]rd1,rd2;
    integer errors = 0;
    
    //connect DUT
    regfile dut(.clk(clk), .we(we), .rs1(rs1), .rs2(rs2), .rd(rd), .wd(wd), .rd1(rd1), .rd2(rd2));
    
    //clock generator: flips every 5ns, period=10ns
    always #5 clk = ~clk;
    
    //compare a value with what we expect
    task check(input [31:0]got, input[31:0] expected, input[127:0]name);
         begin
            if(got!==expected)begin
                $display("FAIL %0s: got=%0d expected=%0d",name,got,expected);
                errors=errors+1;
            end else
                $display("PASS %0s",name);
         end
    endtask
    
    initial begin
        $dumpfile("regfile.vcd");
        $dumpvars("0,tb_regfile");
        
        //test1: writing 42 in x5 and reading it back
        we=1; rd=5; wd=42;
        @(posedge clk); #1;
        we=0;rs1=5;rs2=0;#1;
        check(rd1, 42,"x5 holds 42");
        check(rd2, 0,"x0 holds 0");
        
        //test2: writing to x0 must be ignored
        we=1; rd=0; wd=99;
        @(posedge clk); #1;
        we=0; rs1=0; #1;
        check(rd1,0,"x0 stays 0");
        
        //test3: write disabled, so nothing changes
        we = 0; rd = 5; wd=77;
        @(posedge clk); #1;
        rs1=5;#1;
        check(rd1,42,"x5 unchanged when we=0");
        
        //test4:read 2 regs at same time
        we=1; rd=7;wd=123;
        @(posedge clk); #1;
        we=0;rs1=5;rs2=7;#1;
        check(rd1,42,"rs1=x5");
        check(rd2,123,"rs2=x7");
        
        if(errors==0) $display("ALL TESTS PASSED");
        else $display("%0d TESTS FAILED", errors);
        $finish;
    end
        
endmodule
