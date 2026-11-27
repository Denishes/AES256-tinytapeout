`default_nettype none

// AES_Encryption.v
// AES-256 iterative core: one round per cycle.
// Round keys are generated one round ahead using one shared KeyStep.
//
// Synchronous active-high reset.
// Latency: 14 rising-edge intervals from input capture to ciphertext.
// Initiation interval: 15 cycles (one load cycle + 14 rounds).
//
// start is accepted only when idle. Inputs are captured at acceptance.
// done pulses for one cycle with a new cipher_out. Output holds otherwise.

module AES_Encryption (
    input  wire         clk,
    input  wire         rst,
    input  wire         start,
    input  wire [127:0] Data_in,
    input  wire [255:0] key_in,
    output wire [127:0] cipher_out,
    output reg          done
);

    reg [127:0] state_reg;
    reg [127:0] cipher_r;
    reg [3:0]   round_ctr;

    // During round r, these hold K(r-1) and Kr.
    reg [127:0] key_prev;
    reg [127:0] key_curr;
    reg [7:0]   rcon_reg;

    wire [127:0] key_next;
    wire [127:0] sb_out;
    wire [127:0] sr_out;
    wire [127:0] mc_out;

    assign cipher_out = cipher_r;

    SubBytes u_sb (
        .A(state_reg),
        .B(sb_out)
    );

    Shift_Rows u_sr (
        .b_in(sb_out),
        .b_out(sr_out)
    );

    MixColumn u_mc (
        .c_in(sr_out),
        .c_out(mc_out)
    );

    // Odd current round -> generate an even-numbered next key:
    // RotWord + SubWord + Rcon.
    //
    // Even current round -> generate an odd-numbered next key:
    // SubWord only.
    AES256_KeyStep u_key_step (
        .key_prev    (key_prev),
        .last_word   (key_curr[31:0]),
        .use_rot_rcon(round_ctr[0]),
        .rcon        (rcon_reg),
        .key_next    (key_next)
    );

    function [7:0] next_rcon;
        input [7:0] value;
        begin
            next_rcon = {value[6:0], 1'b0}
                      ^ (value[7] ? 8'h1b : 8'h00);
        end
    endfunction

    always @(posedge clk) begin
        if (rst) begin
            state_reg <= 128'd0;
            cipher_r  <= 128'd0;
            done      <= 1'b0;
            round_ctr <= 4'd0;
            key_prev  <= 128'd0;
            key_curr  <= 128'd0;
            rcon_reg  <= 8'h01;
        end else begin
            done <= 1'b0;
            if (round_ctr == 4'd0) begin
                if (start) begin
                    // Initial AddRoundKey; K0 and K1 come from the input key.
                    state_reg <= Data_in ^ key_in[255:128];
                    key_prev  <= key_in[255:128];
                    key_curr  <= key_in[127:0];
                    rcon_reg  <= 8'h01;
                    round_ctr <= 4'd1;
                end
            end else if (round_ctr < 4'd14) begin
                // Rounds 1..13: prepare the following key in parallel.
                state_reg <= mc_out ^ key_curr;
                key_prev  <= key_curr;
                key_curr  <= key_next;
                if (round_ctr[0])
                    rcon_reg <= next_rcon(rcon_reg);
                round_ctr <= round_ctr + 4'd1;
            end else begin
                // Round 14: no MixColumns. Output remains stable in idle.
                cipher_r  <= sr_out ^ key_curr;
                done      <= 1'b1;
                round_ctr <= 4'd0;
            end
        end
    end

endmodule


// Combinational AES-256 key-schedule step.
//
// Produces one 128-bit round key from the preceding two round keys.
// Four S-box instances are shared across all expansion cycles.
// Registers and control are provided by AES_Encryption.

module AES256_KeyStep (
    input  wire [127:0] key_prev,
    input  wire [31:0]  last_word,
    input  wire         use_rot_rcon,
    input  wire [7:0]   rcon,
    output wire [127:0] key_next
);

    wire [31:0] sbox_input =
        use_rot_rcon
        ? {last_word[23:0], last_word[31:24]}
        : last_word;

    wire [31:0] sub_word;

    Sbox u_s0 (
        .a(sbox_input[31:24]),
        .b(sub_word[31:24])
    );

    Sbox u_s1 (
        .a(sbox_input[23:16]),
        .b(sub_word[23:16])
    );

    Sbox u_s2 (
        .a(sbox_input[15:8]),
        .b(sub_word[15:8])
    );

    Sbox u_s3 (
        .a(sbox_input[7:0]),
        .b(sub_word[7:0])
    );

    wire [31:0] temp =
        sub_word
        ^ (use_rot_rcon ? {rcon, 24'h000000} : 32'd0);

    wire [31:0] w0 = key_prev[127:96] ^ temp;
    wire [31:0] w1 = key_prev[95:64]  ^ w0;
    wire [31:0] w2 = key_prev[63:32]  ^ w1;
    wire [31:0] w3 = key_prev[31:0]   ^ w2;

    assign key_next = {w0, w1, w2, w3};

endmodule

`default_nettype wire
