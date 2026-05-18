`timescale 1ns/1ps

// It is the 32x32 DADDA Tree Partial Product Reducer
// This module reduces the 16 partial products (64-bit each) from a 
// Booth-encoded multiplier into two 64-bit operands (sum & carry)
// which are suitable for final addition using a fast adder.

module dadda_reducer32 (
    input  wire [16*64-1:0] pp_in,      // partial input products
    output wire [63:0] reduced_sum,     // Final sum output
    output wire [63:0] reduced_carry    // Final carry output
);

    //here we are unpacking the 16 partial products into an array

    wire [63:0] pp_array [0:15];
    genvar idx;
    generate
        for (idx = 0; idx < 16; idx = idx + 1) begin : unpack_pp
            assign pp_array[idx] = pp_in[(idx*64)+63 -: 64];
        end
    endgenerate

    // Shifting partial products according to Radix-4 Booth encoding
    // Each successive partial product is shifted left by 2*i bits
    wire [63:0] shifted_pp [0:15];
    assign shifted_pp[0]  = pp_array[0];
    assign shifted_pp[1]  = pp_array[1]  << 2;
    assign shifted_pp[2]  = pp_array[2]  << 4;
    assign shifted_pp[3]  = pp_array[3]  << 6;
    assign shifted_pp[4]  = pp_array[4]  << 8;
    assign shifted_pp[5]  = pp_array[5]  << 10;
    assign shifted_pp[6]  = pp_array[6]  << 12;
    assign shifted_pp[7]  = pp_array[7]  << 14;
    assign shifted_pp[8]  = pp_array[8]  << 16;
    assign shifted_pp[9]  = pp_array[9]  << 18;
    assign shifted_pp[10] = pp_array[10] << 20;
    assign shifted_pp[11] = pp_array[11] << 22;
    assign shifted_pp[12] = pp_array[12] << 24;
    assign shifted_pp[13] = pp_array[13] << 26;
    assign shifted_pp[14] = pp_array[14] << 28;
    assign shifted_pp[15] = pp_array[15] << 30;


    //First stage of CSA reduction (16 -> 10 operands)
    wire [63:0] stage1_sum [0:4], stage1_carry [0:4];
    csa_3to2_64bit csa_stage1_0 (.a(shifted_pp[0]),  .b(shifted_pp[1]),  .c(shifted_pp[2]),  .s(stage1_sum[0]), .cout(stage1_carry[0]));
    csa_3to2_64bit csa_stage1_1 (.a(shifted_pp[3]),  .b(shifted_pp[4]),  .c(shifted_pp[5]),  .s(stage1_sum[1]), .cout(stage1_carry[1]));
    csa_3to2_64bit csa_stage1_2 (.a(shifted_pp[6]),  .b(shifted_pp[7]),  .c(shifted_pp[8]),  .s(stage1_sum[2]), .cout(stage1_carry[2]));
    csa_3to2_64bit csa_stage1_3 (.a(shifted_pp[9]),  .b(shifted_pp[10]), .c(shifted_pp[11]), .s(stage1_sum[3]), .cout(stage1_carry[3]));
    csa_3to2_64bit csa_stage1_4 (.a(shifted_pp[12]), .b(shifted_pp[13]), .c(shifted_pp[14]), .s(stage1_sum[4]), .cout(stage1_carry[4]));


    // Second stage of CSA reduction (10 -> 5 operands)
    wire [63:0] stage2_sum [0:2], stage2_carry [0:2];
    csa_3to2_64bit csa_stage2_0 (.a(stage1_sum[0]), .b(stage1_sum[1]), .c(stage1_sum[2]), .s(stage2_sum[0]), .cout(stage2_carry[0]));
    csa_3to2_64bit csa_stage2_1 (.a(stage1_sum[3]), .b(stage1_sum[4]), .c(shifted_pp[15]), .s(stage2_sum[1]), .cout(stage2_carry[1]));
    csa_3to2_64bit csa_stage2_2 (
        .a({stage1_carry[0][62:0],1'b0}),
        .b({stage1_carry[1][62:0],1'b0}),
        .c({stage1_carry[2][62:0],1'b0}),
        .s(stage2_sum[2]),
        .cout(stage2_carry[2])
    );


    // Third stage (5 -> 2 operands)
    wire [63:0] stage3_sum [0:1], stage3_carry [0:1];
    csa_3to2_64bit csa_stage3_0 (.a(stage2_sum[0]), .b(stage2_sum[1]), .c(stage2_sum[2]), .s(stage3_sum[0]), .cout(stage3_carry[0]));
    csa_3to2_64bit csa_stage3_1 (
        .a({stage2_carry[0][62:0],1'b0}),
        .b({stage2_carry[1][62:0],1'b0}),
        .c({stage2_carry[2][62:0],1'b0}),
        .s(stage3_sum[1]),
        .cout(stage3_carry[1])
    );


    // Fourth stage (2 -> 2 operands ready for final addition)
    wire [63:0] stage4_sum [0:1], stage4_carry [0:1];
    csa_3to2_64bit csa_stage4_0 (.a(stage3_sum[0]), .b(stage3_sum[1]), .c({stage1_carry[3][62:0],1'b0}), .s(stage4_sum[0]), .cout(stage4_carry[0]));
    csa_3to2_64bit csa_stage4_1 (.a({stage3_carry[0][62:0],1'b0}), .b({stage3_carry[1][62:0],1'b0}), .c({stage1_carry[4][62:0],1'b0}), .s(stage4_sum[1]), .cout(stage4_carry[1]));

  
    //Fifth stage (final reduction to two operands)
    wire [63:0] stage5_sum, stage5_carry;
    csa_3to2_64bit csa_stage5_0 (.a(stage4_sum[0]), .b(stage4_sum[1]), .c({stage4_carry[0][62:0],1'b0}), .s(stage5_sum), .cout(stage5_carry));

   
    // Final carry save adder to produce reduced sum and carry
 
    wire [63:0] final_carry_temp;
    csa_3to2_64bit csa_stage6_0 (
        .a(stage5_sum),
        .b({stage5_carry[62:0],1'b0}),
        .c({stage4_carry[1][62:0],1'b0}),
        .s(reduced_sum),
        .cout(final_carry_temp)
    );

    // Shifting the carry by 1 to align with final sum
    assign reduced_carry = {final_carry_temp[62:0],1'b0};

endmodule
