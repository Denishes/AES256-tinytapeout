// SubBytes.v
module SubBytes(
    input  wire [127:0] A,   // state_in
    output wire [127:0] B    // state_out
);
    genvar i;
    generate
        // MSB-first: byte 0 = [127:120], ..., byte 15 = [7:0]
        for (i = 0; i < 16; i = i + 1) begin : SB
            Sbox  u (.a(A[127 - 8*i -: 8]), .b(B[127 - 8*i -: 8]));
        end
    endgenerate
endmodule
