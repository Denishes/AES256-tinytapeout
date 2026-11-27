`timescale 1ns/1ps
module tb_sbox;
    reg [7:0] a;
    wire [7:0] b;
    reg [7:0] expected [0:255];
    integer i;
    Sbox dut(.a(a), .b(b));
    initial begin
        $readmemh("sbox.hex", expected);
        for (i=0; i<256; i=i+1) begin
            a = i[7:0];
            #1;
            if (b !== expected[i])
                $fatal(1, "Sbox %02x got %02x expected %02x", a, b, expected[i]);
        end
        $display("PASS: all 256 S-box inputs");
        $finish;
    end
endmodule
