`timescale 1ns/1ps

// It is the 32x32 Combinational Multiplier
// This module implements a purely combinational 32x32 signed multiplier using Radix-4 Booth encoding,
// a Dadda tree reduction, and a 64-bit
// Kogge-Stone adder for the final summation of partial products.

module comb_mult32x32 (
    input  wire signed [31:0] multiplicand, // 32-bit signed multiplicand
    input  wire signed [31:0] multiplier,   // 32-bit signed multiplier
    output wire signed [63:0] result        // 64-bit signed product
);

    // Generating the partial products using Radix-4 Booth encoder
    // Each partial product is 64-bit wide, total 16 partial products

    wire [16*64-1:0] pp_vec;
    radix4_booth_encoder booth_unit (
        .multiplicand(multiplicand),
        .multiplier(multiplier),
        .pp_out(pp_vec)
    );

    // Reduce all 16 partial products to two operands using
    // a Dadda Tree. This performs the 3:2 compression repeatedly

    wire [63:0] dadda_sum, dadda_carry;
    dadda_tree_reducer reducer_unit (
        .pp(pp_vec),
        .final_sum(dadda_sum),
        .final_carry(dadda_carry)
    );

    // Final addition of the two reduced operands using
    // a fast 64-bit Kogge-Stone adder
 
    kogge_stone_adder_64bit final_adder (
        .a(dadda_sum),
        .b(dadda_carry),
        .sum(result)
    );

endmodule
