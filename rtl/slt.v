`timescale 1ns/1ps

// It is the 32-bit Signed Comparison (Set Less Than) Operation
// This module computes SLT(a, b) for 32-bit signed integers.
// It outputs 1 if a < b, otherwise 0.
// It uses a 32-bit Kogge-Stone adder to compute a - b.

module slt32_opt (
    input  wire signed [31:0] operandA,   // First input operand
    input  wire signed [31:0] operandB,   // Second input operand
    output wire result_slt                // Output: 1 if operandA < operandB
);

    // Subtract operandB from operandA
    // Using 2's complement
    wire [31:0] diff_out;
    wire dummy_carry;  // Carry-out not used for SLT

    kogge_stone_adder_32bit adder_sub (
        .a(operandA),
        .b(~operandB),
        .cin(1'b1),
        .sum(diff_out),
        .cout(dummy_carry)
    );

    // Extracting the sign bits
    wire sign_a      = operandA[31];
    wire sign_b      = operandB[31];
    wire sign_diff   = diff_out[31]; 


    // Detecting the signed overflow
    wire overflow_flag = (sign_a != sign_b) & (sign_diff == sign_b);

    // it gives 1 if a < b in signed comparison
    assign result_slt = sign_diff ^ overflow_flag;

endmodule
