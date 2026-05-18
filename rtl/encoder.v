`timescale 1ns/1ps
// MODULE: Radix-4 Booth Encoder (Optimized for 32-bit multiplier)
// This module generates 16 partial products for a 32-bit multiplier using Radix-4 Booth encoding. It doubles the multiplicand
// when needed and applies proper sign extensions.
//======================================================================
module radix4_booth_encoder (
    input  wire signed [31:0] multiplicand,
    input  wire signed [31:0] multiplier,
    output wire [16*64-1:0] pp_out  // Concatenated 16 partial products of 64-bit each
);

    
    // Sign-extend the multiplicand to 64 bits
    // ------------------------------------------------------------------
    wire signed [63:0] mc_ext = {{32{multiplicand[31]}}, multiplicand};
    wire signed [63:0] mc_2x = mc_ext << 1;

    // Extend multiplier with an extra 0 for Booth processing
    wire [32:0] ml_ext = {multiplier, 1'b0};

    genvar idx;
    generate
        for (idx = 0; idx < 16; idx = idx + 1) begin : booth_loop
            // Extract 3 bits per Booth slice
            wire [2:0] booth_slice = ml_ext[(2*idx)+2 -: 3];

            reg signed [63:0] partial_product;

            // --------------------------------------------------------------
            // Booth encoding decision
            // 000, 111 -> 0
            // 001, 010 -> +M
            // 011       -> +2M
            // 100       -> -2M
            // 101, 110 -> -M
            // --------------------------------------------------------------
            always @(*) begin
                case (booth_slice)
                    3'b000: partial_product = 0;
                    3'b001: partial_product = mc_ext;
                    3'b010: partial_product = mc_ext;
                    3'b011: partial_product = mc_2x;
                    3'b100: partial_product = -mc_2x;
                    3'b101: partial_product = -mc_ext;
                    3'b110: partial_product = -mc_ext;
                    3'b111: partial_product = 0;
                    default: partial_product = 0;
                endcase
            end

            // Assign each partial product to the correct slice in the output vector
            assign pp_out[(idx*64)+63 -: 64] = partial_product;
        end
    endgenerate

endmodule
