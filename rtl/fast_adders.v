`timescale 1ns/1ps

// This is the 32-bit adder based on the Kogge–Stone prefix structure.
//=======================================================================================================
module fast_ksa32(
    input  wire [31:0] inA,        // Input operand A
    input  wire [31:0] inB,        // Input operand B
    input  wire        carry_in,   // Initial carry input
    output wire [31:0] outSum,     // Final 32-bit sum
    output wire        carry_out   // Carry output from MSB
);

 
    // Each bit computes its own "propagate" (XOR) and "generate" (AND) signals.
    wire [31:0] prop_0 = inA ^ inB;
    wire [31:0] gen_0  = inA & inB;

    // Intermediate wires for each stage of the prefix tree
    wire [31:0] prop_1, gen_1;
    wire [31:0] prop_2, gen_2;
    wire [31:0] prop_3, gen_3;
    wire [31:0] prop_4, gen_4;
    wire [31:0] prop_5, gen_5;

    genvar j; 

    // Each bit combines information from its immediate left neighbor
    generate
        for (j = 0; j < 32; j = j + 1) begin : L1
            if (j >= 1) begin
                assign prop_1[j] = prop_0[j] & prop_0[j - 1];
                assign gen_1[j]  = gen_0[j] | (prop_0[j] & gen_0[j - 1]);
            end else begin
                assign prop_1[j] = prop_0[j];
                assign gen_1[j]  = gen_0[j];
            end
        end
    endgenerate


    // Combines carry information from 2-bit apart groups.
    generate
        for (j = 0; j < 32; j = j + 1) begin : L2
            if (j >= 2) begin
                assign prop_2[j] = prop_1[j] & prop_1[j - 2];
                assign gen_2[j]  = gen_1[j] | (prop_1[j] & gen_1[j - 2]);
            end else begin
                assign prop_2[j] = prop_1[j];
                assign gen_2[j]  = gen_1[j];
            end
        end
    endgenerate

    // ----------------------------------------------------------------------------------
    generate
        for (j = 0; j < 32; j = j + 1) begin : L3
            if (j >= 4) begin
                assign prop_3[j] = prop_2[j] & prop_2[j - 4];
                assign gen_3[j]  = gen_2[j] | (prop_2[j] & gen_2[j - 4]);
            end else begin
                assign prop_3[j] = prop_2[j];
                assign gen_3[j]  = gen_2[j];
            end
        end
    endgenerate

    // --------------------------------------------------------------------------------------
    generate
        for (j = 0; j < 32; j = j + 1) begin : L4
            if (j >= 8) begin
                assign prop_4[j] = prop_3[j] & prop_3[j - 8];
                assign gen_4[j]  = gen_3[j] | (prop_3[j] & gen_3[j - 8]);
            end else begin
                assign prop_4[j] = prop_3[j];
                assign gen_4[j]  = gen_3[j];
            end
        end
    endgenerate

    // --------------------------------------------------------------------------- ----------------
    generate
        for (j = 0; j < 32; j = j + 1) begin : L5
            if (j >= 16) begin
                assign prop_5[j] = prop_4[j] & prop_4[j - 16];
                assign gen_5[j]  = gen_4[j] | (prop_4[j] & gen_4[j - 16]);
            end else begin
                assign prop_5[j] = prop_4[j];
                assign gen_5[j]  = gen_4[j];
            end
        end
    endgenerate

    // Final Carry and Sum Computation
    wire [32:0] c_vec;
    assign c_vec[0] = carry_in;

    // Compute all carry bits in parallel using the final generate/propagate signals.
    assign c_vec[32:1] = gen_5 | (prop_5 & {32{carry_in}});

    // Final sum and carry out computation.
    assign outSum   = prop_0 ^ c_vec[31:0];
    assign carry_out = c_vec[32];

endmodule

// MODULE: KS64_AdderCore
// A 64-bit variant of the Kogge–Stone adder. Commonly used within
// multipliers for partial product accumulation due to its low delay.
//======================================================================
module fast_ksa64 (
    input  wire [63:0] x_in,    // First input operand
    input  wire [63:0] y_in,    // Second input operand
    output wire [63:0] sum_out  // Computed 64-bit sum
);

    // Initial generate and propagate signals for each bit
    wire [63:0] prop0 = x_in ^ y_in;
    wire [63:0] gen0  = x_in & y_in;

    // Intermediate signals for each prefix level
    wire [63:0] p1, g1, p2, g2, p3, g3, p4, g4, p5, g5, p6, g6;

    genvar t;

    // allowing all carry signals to be computed in log2(N) time.
    generate
        for (t = 0; t < 64; t = t + 1) begin : S1
            if (t >= 1) begin
                assign p1[t] = prop0[t] & prop0[t - 1];
                assign g1[t] = gen0[t] | (prop0[t] & gen0[t - 1]);
            end else begin
                assign p1[t] = prop0[t];
                assign g1[t] = gen0[t];
            end
        end
    endgenerate

    generate
        for (t = 0; t < 64; t = t + 1) begin : S2
            if (t >= 2) begin
                assign p2[t] = p1[t] & p1[t - 2];
                assign g2[t] = g1[t] | (p1[t] & g1[t - 2]);
            end else begin
                assign p2[t] = p1[t];
                assign g2[t] = g1[t];
            end
        end
    endgenerate

    generate
        for (t = 0; t < 64; t = t + 1) begin : S3
            if (t >= 4) begin
                assign p3[t] = p2[t] & p2[t - 4];
                assign g3[t] = g2[t] | (p2[t] & g2[t - 4]);
            end else begin
                assign p3[t] = p2[t];
                assign g3[t] = g2[t];
            end
        end
    endgenerate

    generate
        for (t = 0; t < 64; t = t + 1) begin : S4
            if (t >= 8) begin
                assign p4[t] = p3[t] & p3[t - 8];
                assign g4[t] = g3[t] | (p3[t] & g3[t - 8]);
            end else begin
                assign p4[t] = p3[t];
                assign g4[t] = g3[t];
            end
        end
    endgenerate

    generate
        for (t = 0; t < 64; t = t + 1) begin : S5
            if (t >= 16) begin
                assign p5[t] = p4[t] & p4[t - 16];
                assign g5[t] = g4[t] | (p4[t] & g4[t - 16]);
            end else begin
                assign p5[t] = p4[t];
                assign g5[t] = g4[t];
            end
        end
    endgenerate

    generate
        for (t = 0; t < 64; t = t + 1) begin : S6
            if (t >= 32) begin
                assign p6[t] = p5[t] & p5[t - 32];
                assign g6[t] = g5[t] | (p5[t] & g5[t - 32]);
            end else begin
                assign p6[t] = p5[t];
                assign g6[t] = g5[t];
            end
        end
    endgenerate

    // Shifted carry values are combined with propagate bits to get the result.
    wire [63:0] carry_mask = {g6[62:0], 1'b0};
    assign sum_out = prop0 ^ carry_mask;

endmodule



// MODULE: ThreeTwo_Compressor64
// DESCRIPTION:
// Implements a 3:2 Carry-Save Adder (CSA).
// It compresses three input operands into two outputs: sum and carry,
// which can be added later using a fast adder.
//======================================================================
module csa_3to2_64 (
    input  wire [63:0] opA,       // First input operand
    input  wire [63:0] opB,       // Second input operand
    input  wire [63:0] opC,       // Third input operand
    output wire [63:0] sumPart,   // Partial sum output
    output wire [63:0] carryPart  // Partial carry output
);
    // Bitwise sum and carry computation (full-adder logic)
    assign sumPart   = opA ^ opB ^ opC;
    assign carryPart = (opA & opB) | (opB & opC) | (opA & opC);
endmodule
