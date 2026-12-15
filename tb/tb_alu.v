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

    reg  [31:0] a, b;
    reg  [3:0]  ctrl;
    wire [31:0] result;
    wire        zero;
    integer     errors = 0;

    alu dut (.a(a), .b(b), .alu_control(ctrl), .result(result), .zero(zero));

    task check(input [31:0] expected);
        begin
            #1;
            if (result !== expected) begin
                $display("FAIL: a=%h b=%h ctrl=%b got=%h expected=%h",
                         a, b, ctrl, result, expected);
                errors = errors + 1;
            end else
                $display("PASS: ctrl=%b result=%h", ctrl, result);
        end
    endtask

    initial begin
        $dumpfile("alu.vcd");
        $dumpvars(0, tb_alu);

        // ---- Original operations ----
        a = 10; b = 4;
        ctrl = 4'b0000; check(14);    // add
        ctrl = 4'b0001; check(6);     // sub
        ctrl = 4'b0010; check(0);     // and
        ctrl = 4'b0011; check(14);    // or

        // ---- Zero flag ----
        a = 5; b = 5; ctrl = 4'b0001; check(0);
        if (zero !== 1'b1) begin
            $display("FAIL: zero flag not set");
            errors = errors + 1;
        end

        // ---- Corner cases ----
        a = 0;            b = 0;            ctrl = 4'b0000; check(0);
        a = 32'hFFFFFFFF; b = 1;            ctrl = 4'b0000; check(0);
        a = 0;            b = 1;            ctrl = 4'b0001; check(32'hFFFFFFFF);
        a = 32'hFFFFFFFF; b = 32'hFFFFFFFF; ctrl = 4'b0010; check(32'hFFFFFFFF);

        // ---- New operations ----
        a = 10;           b = 4;  ctrl = 4'b0100; check(32'd14);        // xor
        a = 1;            b = 4;  ctrl = 4'b0101; check(32'd16);        // sll
        a = 32'h80000000; b = 4;  ctrl = 4'b0110; check(32'h08000000);  // srl
        a = 32'h80000000; b = 4;  ctrl = 4'b0111; check(32'hF8000000);  // sra
        a = 32'hFFFFFFFF; b = 1;  ctrl = 4'b1000; check(32'd1);         // slt: -1 < 1
        a = 32'hFFFFFFFF; b = 1;  ctrl = 4'b1001; check(32'd0);         // sltu
        a = 1;            b = 2;  ctrl = 4'b1000; check(32'd1);         // slt: 1 < 2
        a = 2;            b = 1;  ctrl = 4'b1000; check(32'd0);         // slt: 2 < 1
        a = 32'h7FFFFFFF; b = 1;           ctrl = 4'b1010; check(32'h7FFFFFFF);  // sadd clamps high
        a = 32'h80000000; b = 32'hFFFFFFFF; ctrl = 4'b1010; check(32'h80000000);  // sadd clamps low
        a = 100;          b = 100;         ctrl = 4'b1010; check(32'd200);        // sadd, no overflow

        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TESTS FAILED", errors);
        $finish;
    end
endmodule
