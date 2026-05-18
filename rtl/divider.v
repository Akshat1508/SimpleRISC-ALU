//======================================================================
// MODULE: signed_divider32
// DESCRIPTION:
// 32-bit Signed Divider (Combinational Non-Restoring Approach)
// Performs division of two 32-bit signed integers in a single cycle.
//======================================================================
`timescale 1ns/1ps

module signed_divider32 (
    input  wire signed [31:0] num_in,     // Dividend
    input  wire signed [31:0] den_in,     // Divisor
    output wire signed [31:0] quotient_out,
    output wire signed [31:0] remainder_out
);

    // Handling the exceptional case 
    wire invalid_div = (den_in == 0);

    // Extracting the sign bits
    wire num_sign = num_in[31];
    wire den_sign = den_in[31];
    wire result_sign = num_sign ^ den_sign;

    // Taking absolute values
    wire [31:0] num_abs = num_sign ? (~num_in + 1) : num_in;
    wire [31:0] den_abs = den_sign ? (~den_in + 1) : den_in;

    // Core Non-Restoring Division 
    reg  [31:0] q_reg;
    reg  [31:0] rem_reg;
    integer k;

    always @(*) begin
        rem_reg = 0;
        q_reg   = 0;

        for (k = 31; k >= 0; k = k - 1) begin
            // Left shift remainder and bring next bit
            rem_reg = {rem_reg[30:0], num_abs[k]};

            if (rem_reg[31] == 0) begin
                rem_reg = rem_reg - den_abs;
            end else begin
                rem_reg = rem_reg + den_abs;
            end

            // Assigning the quotient bit based on sign of remainder
            if (rem_reg[31] == 0)
                q_reg[k] = 1'b1;
            else
                q_reg[k] = 1'b0;
        end

        // Correction step
        if (rem_reg[31] == 1)
            rem_reg = rem_reg + den_abs;
    end

    // Applying the final sign corrections 
    assign quotient_out  = invalid_div ? 32'd0 : (result_sign ? (~q_reg + 1) : q_reg);
    assign remainder_out = invalid_div ? 32'd0 : (num_sign   ? (~rem_reg + 1) : rem_reg);

endmodule
