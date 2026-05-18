`timescale 1ns/1ps

// It is the 32-bit General Barrel Shifter used for shifting the operations
// it is the that module implements a 32-bit barrel shifter supporting
// It supports Logical left shift, Logical right shift, supports Arithmetic right shift

module shifter32_opt (
    input  wire [31:0] input_data,    // Input data to be shifted
    input  wire [4:0]  shift_value,   // Shift amount (0-31)
    input  wire [1:0]  shift_mode,    // 00: LSL, 01: LSR, 10: ASR
    output wire [31:0] output_data    // Result after shift
);

    // Determining the shift type
    wire is_left_shift   = (shift_mode == 2'b00); // Logical left
    wire is_arith_shift  = (shift_mode == 2'b10); // Arithmetic right

    // Reversing input for left shift
    wire [31:0] reversed_data;
    genvar i;
    generate
        for (i = 0; i < 32; i = i + 1) begin : rev_in_gen
            assign reversed_data[i] = input_data[31 - i];
        end
    endgenerate

    // Preparing input for the stages
    wire [31:0] stage_input = is_left_shift ? reversed_data : input_data;

    // For arithmetic right shift, we are just  replicate sign bit; otherwise use 0
    wire shift_fill = is_arith_shift ? input_data[31] : 1'b0;

    // Stage-by-stage shifting
    wire [31:0] s0, s1, s2, s3, s4;

    assign s0 = shift_value[0] ? {shift_fill, stage_input[31:1]} : stage_input;
    assign s1 = shift_value[1] ? {{2{shift_fill}}, s0[31:2]}     : s0;
    assign s2 = shift_value[2] ? {{4{shift_fill}}, s1[31:4]}     : s1;
    assign s3 = shift_value[3] ? {{8{shift_fill}}, s2[31:8]}     : s2;
    assign s4 = shift_value[4] ? {{16{shift_fill}}, s3[31:16]}   : s3;

    // Reversing the output if it was a left shift
    wire [31:0] final_data;
    generate
        for (i = 0; i < 32; i = i + 1) begin : rev_out_gen
            assign final_data[i] = s4[31 - i];
        end
    endgenerate

    assign output_data = is_left_shift ? final_data : s4;

endmodule
