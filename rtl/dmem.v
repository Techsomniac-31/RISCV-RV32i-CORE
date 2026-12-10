`timescale 1ns / 1ps

// Data memory with byte / halfword / word access.
module dmem (
    input         clk,
    input         mem_write,
    input  [2:0]  funct3,        // size and signedness of the access
    input  [31:0] addr,
    input  [31:0] wdata,
    output reg [31:0] rdata
);
    reg [31:0] mem [0:63];
    integer i;
    initial for (i = 0; i < 64; i = i + 1) mem[i] = 32'b0;

    wire [31:0] word = mem[addr[7:2]];   // the 32-bit word containing the address
    wire [1:0]  boff = addr[1:0];        // which byte inside the word

    // Pick the addressed byte / halfword out of the word
    wire [7:0]  b = (boff == 2'd0) ? word[7:0]   :
                    (boff == 2'd1) ? word[15:8]  :
                    (boff == 2'd2) ? word[23:16] : word[31:24];
    wire [15:0] h = addr[1] ? word[31:16] : word[15:0];

    // ---- Load: extend to 32 bits ----
    always @(*) begin
        case (funct3)
            3'b000:  rdata = {{24{b[7]}},  b};   // lb  (copy sign bit)
            3'b001:  rdata = {{16{h[15]}}, h};   // lh
            3'b100:  rdata = {24'b0, b};         // lbu (fill with zeros)
            3'b101:  rdata = {16'b0, h};         // lhu
            default: rdata = word;               // lw
        endcase
    end

    // ---- Store: change only the chosen bytes ----
    reg [31:0] new_word;
    always @(*) begin
        new_word = word;                         // start from the old word
        case (funct3[1:0])
            2'b00: case (boff)                   // sb
                2'd0:    new_word[7:0]   = wdata[7:0];
                2'd1:    new_word[15:8]  = wdata[7:0];
                2'd2:    new_word[23:16] = wdata[7:0];
                default: new_word[31:24] = wdata[7:0];
            endcase
            2'b01: if (addr[1]) new_word[31:16] = wdata[15:0];   // sh
                   else         new_word[15:0]  = wdata[15:0];
            default: new_word = wdata;                           // sw
        endcase
    end

    always @(posedge clk)
        if (mem_write)
            mem[addr[7:2]] <= new_word;
endmodule