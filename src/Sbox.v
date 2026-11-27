// AES S-box in GF(((2^4)^2)), optimized for area (composite field arithmetic)
module Sbox(input  [7:0] a, output [7:0] b);
  // Intermediate wires
  wire [7:0] B, C, D;
  wire [7:0] Z;
  wire R1, R2, R3, R4, R5, R6, R7, R8, R9;
  wire T1, T2, T3, T4, T5, T6, T7, T8, T9;

  // Change of basis (GF(2^8) to GF((2^4)^2)), combined with inverse affine pre-transform
  assign R1 = a[7] ^ a[5];
  assign R2 = a[7] ~^ a[4];        // XNOR
  assign R3 = a[6] ^ a[0];
  assign R4 = a[5] ~^ R3;         // XNOR
  assign R5 = a[4] ^ R4;
  assign R6 = a[3] ^ a[0];
  assign R7 = a[2] ^ R1;
  assign R8 = a[1] ^ R3;
  assign R9 = a[3] ^ R8;
  assign B[7] = R7 ~^ R8;         // XNOR
  assign B[6] = R5;
  assign B[5] = a[1] ^ R4;
  assign B[4] = R1 ~^ R3;         // XNOR
  assign B[3] = a[1] ^ R2 ^ R6;
  assign B[2] = ~a[0];
  assign B[1] = R4;
  assign B[0] = a[2] ~^ R9;       // XNOR

  // Apply bitwise inversion (corresponds to adding the fixed affine constant)
  assign Z = ~B;

  // Finite field inversion in GF(2^8) using composite fields
  GF_INV_8 inv_inst(.A(Z), .Q(C));

  // Change of basis back to GF(2^8) (from composite field), combined with forward affine transform
  assign T1  = C[7] ^ C[3];
  assign T2  = C[6] ^ C[4];
  assign T3  = C[6] ^ C[0];
  assign T4  = C[5] ~^ C[3];      // XNOR
  assign T5  = C[5] ~^ T1;       // XNOR
  assign T6  = C[5] ~^ C[1];      // XNOR
  assign T7  = C[4] ~^ T6;       // XNOR
  assign T8  = C[2] ^ T4;
  assign T9  = C[1] ^ T2;
  assign D[7] = T4;
  assign D[6] = T1;
  assign D[5] = T3;
  assign D[4] = T5;
  assign D[3] = T2 ^ T5;
  assign D[2] = T3 ^ T8;
  assign D[1] = T7;
  assign D[0] = T9;

  // Apply bitwise inversion to get final S-box output (completing affine transform)
  assign b = ~D;
endmodule

// ---------- Submodules for composite field arithmetic ----------

// GF(2^8) multiplicative inversion using GF((2^4)^2) (normal basis [d^16, d])
module GF_INV_8(input [7:0] A, output [7:0] Q);
  wire [3:0] a, b, c, d, p, q;
  wire [1:0] sa, sb, sd;
  wire al, ah, aa, bl, bh, bb, dl, dh, dd;
  wire c1, c2, c3;
  // Split into GF(2^4) subfield elements
  assign a  = A[7:4];
  assign b  = A[3:0];
  // Compute shared factors in GF(2^4)
  assign sa = a[3:2] ^ a[1:0];
  assign sb = b[3:2] ^ b[1:0];
  assign al = a[1]   ^ a[0];
  assign ah = a[3]   ^ a[2];
  assign aa = sa[1]  ^ sa[0];
  assign bl = b[1]   ^ b[0];
  assign bh = b[3]   ^ b[2];
  assign bb = sb[1]  ^ sb[0];
  // Optimized computation of c = a * b (with scaling) in GF(2^4)
  assign c1 = ~(ah & bh);
  assign c2 = ~(sa[0] & sb[0]);
  assign c3 = ~(aa & bb);
  assign c = {
    ( ~(sa[0] | sb[0]) ^ (~(a[3] & b[3])) ) ^ c1 ^ c3,
    ( ~(sa[1] | sb[1]) ^ (~(a[2] & b[2])) ) ^ c1 ^ c2,
    ( ~(al    | bl   ) ^ (~(a[1] & b[1])) ) ^ c2 ^ c3,
    ( ~(a[0]  | b[0])  ^ (~(al   & bl))   ) ^ (~(sa[1] & sb[1])) ^ c2
  };
  // Invert in GF(2^4)
  GF_INV_4 dinv(.A(c), .Q(d));
  // Compute shared factors from d (in GF(2^4))
  assign sd = d[3:2] ^ d[1:0];
  assign dl = d[1]   ^ d[0];
  assign dh = d[3]   ^ d[2];
  assign dd = sd[1]  ^ sd[0];
  // Multiply d^{-1} with original subfield parts a and b to get p and q
  GF_MULS_4 pmul(.A(d), .a(sd), .Al(dl), .Ah(dh), .aa(dd),
                .B(b), .b(sb), .Bl(bl), .Bh(bh), .bb(bb), .Q(p));
  GF_MULS_4 qmul(.A(d), .a(sd), .Al(dl), .Ah(dh), .aa(dd),
                .B(a), .b(sa), .Bl(al), .Bh(ah), .bb(aa), .Q(q));
  assign Q = { p, q };  // recombine into GF(2^8) (p = high nibble, q = low nibble)
endmodule

// GF(2^4) multiplicative inversion using GF((2^2)^2) (normal basis [α^8, α^2])
module GF_INV_4(input [3:0] A, output [3:0] Q);
  wire [1:0] a, b, c, d, p, q;
  wire sa, sb, sd;
  assign a  = A[3:2];
  assign b  = A[1:0];
  assign sa = a[1] ^ a[0];
  assign sb = b[1] ^ b[0];
  // Optimized computation of c = a * b (with scaling) in GF(2^2)
  assign c = {
    ~(a[1] | b[1]) ^ (~(sa & sb)),
    ~(sa   | sb)   ^ (~(a[0] & b[0]))
  };
  // Invert in GF(2^2) (squaring in GF(2^4) corresponds to squaring in GF(2^2) here)
  GF_SQ_2 dinv(.A(c), .Q(d));
  // Compute shared factor
  assign sd = d[1] ^ d[0];
  // Multiply d^{-1} with original parts a and b to get p and q
  GF_MULS_2 pmul(.A(d), .ab(sd), .B(b), .cd(sb), .Q(p));
  GF_MULS_2 qmul(.A(d), .ab(sd), .B(a), .cd(sa), .Q(q));
  assign Q = { p, q };  // combine into GF(2^4)
endmodule

// GF(2^2) squaring (normal basis [Ω^2, Ω] – here just swaps bits)
module GF_SQ_2(input [1:0] A, output [1:0] Q);
  assign Q = { A[0], A[1] };
endmodule

// GF(2^2) multiplier (with shared factor inputs)
module GF_MULS_2(input [1:0] A, input ab,
                 input [1:0] B, input cd,
                 output [1:0] Q);
  wire abcd, p, q;
  assign abcd = ~(ab & cd);                     // NAND of shared factor bits
  assign p = (~(A[1] & B[1])) ^ abcd;
  assign q = (~(A[0] & B[0])) ^ abcd;
  assign Q = { p, q };
endmodule

// GF(2^2) multiply-and-scale-by-N (N = ω^2) with shared factors
module GF_MULS_SCL_2(input [1:0] A, input ab,
                     input [1:0] B, input cd,
                     output [1:0] Q);
  wire t, p, q;
  assign t = ~(A[0] & B[0]);                    // NAND of least significant bits
  assign p = (~(ab & cd)) ^ t;
  assign q = (~(A[1] & B[1])) ^ t;
  assign Q = { p, q };
endmodule

// GF(2^4) multiplier (with shared subfield factors) – multiplies two 4-bit elements
module GF_MULS_4(input [3:0] A, input [1:0] a, input Al, input Ah, input aa,
                 input [3:0] B, input [1:0] b, input Bl, input Bh, input bb,
                 output [3:0] Q);
  wire [1:0] ph, pl, p;
  // Multiply high halves and low halves in GF(2^2)
  GF_MULS_2 himul(.A(A[3:2]), .ab(Ah), .B(B[3:2]), .cd(Bh), .Q(ph));
  GF_MULS_2 lomul(.A(A[1:0]), .ab(Al), .B(B[1:0]), .cd(Bl), .Q(pl));
  // Multiply cross terms and scale (adds the subfield cross-product factor)
  GF_MULS_SCL_2 summul(.A(a), .ab(aa), .B(b), .cd(bb), .Q(p));
  // Combine results (ph and pl are 2-bit halves)
  assign Q = { (ph ^ p), (pl ^ p) };
endmodule
