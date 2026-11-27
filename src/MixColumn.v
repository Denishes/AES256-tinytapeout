// MixColumn.v
// Forward MixColumns for AES encryption (×2, ×3, ×1 multipliers)

module MixColumn(
    input  wire [127:0] c_in,
    output wire [127:0] c_out
);

    // xtime: multiply by {02} in GF(2^8) with poly x^8+x^4+x^3+x+1 (0x1B)
    function [7:0] xtime(input [7:0] b);
        xtime = {b[6:0],1'b0} ^ (8'h1B & {8{b[7]}});
    endfunction

    // mul by {01},{02},{03}
    function [7:0] mul(input [7:0] b, input [7:0] m);
        begin
            case (m)
                8'h01: mul = b;
                8'h02: mul = xtime(b);
                8'h03: mul = xtime(b) ^ b; // 2*b ^ b
                default: mul = 8'h00;
            endcase
        end
    endfunction

    genvar col;
    generate
        for (col = 0; col < 4; col = col + 1) begin : COLS
            wire [7:0] s0 = c_in[127 - col*32 -: 8];
            wire [7:0] s1 = c_in[119 - col*32 -: 8];
            wire [7:0] s2 = c_in[111 - col*32 -: 8];
            wire [7:0] s3 = c_in[103 - col*32 -: 8];

            assign c_out[127 - col*32 -: 8] = mul(s0,8'h02) ^ mul(s1,8'h03) ^ mul(s2,8'h01) ^ mul(s3,8'h01);
            assign c_out[119 - col*32 -: 8] = mul(s0,8'h01) ^ mul(s1,8'h02) ^ mul(s2,8'h03) ^ mul(s3,8'h01);
            assign c_out[111 - col*32 -: 8] = mul(s0,8'h01) ^ mul(s1,8'h01) ^ mul(s2,8'h02) ^ mul(s3,8'h03);
            assign c_out[103 - col*32 -: 8] = mul(s0,8'h03) ^ mul(s1,8'h01) ^ mul(s2,8'h01) ^ mul(s3,8'h02);
        end
    endgenerate

endmodule
