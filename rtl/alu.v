`timescale 1ns/1ps

// `include "decode.vh"
`include "fast_adders.v"
`include "tree_reducer.v"
`include "encoder.v"
`include "slt.v"
`include "shifter.v"
`include "multiplier.v"
`include "divider.v"


`define ALU_ADD  4'h0
`define ALU_SUB  4'h1
`define ALU_AND  4'h2
`define ALU_OR   4'h3
`define ALU_XOR  4'h4
`define ALU_SLT  4'h5
`define ALU_SLL  4'h6
`define ALU_SRL  4'h7
`define ALU_SRA  4'h8
`define ALU_PASS 4'h9  // Passes 'b'
`define ALU_NOT  4'hA  // Calculates '~b'
`define ALU_MUL  4'hB
`define ALU_DIV  4'hC
`define ALU_MOD  4'hD

// TOP-LEVEL SINGLE-CYCLE ALU MODULE

module alu (
    input  wire [31:0] a,
    input  wire [31:0] b,
    input  wire [3:0]  op,
    output reg  [31:0] y,
    output wire        zero
);
    // Wires for all unit outputs
    wire [31:0] add_result;
    wire add_cout;

    wire signed [63:0] mul_result;

    wire signed [31:0] div_quotient;
    wire signed [31:0] div_remainder;

    wire [31:0] shift_result;

    wire [31:0] and_result = a & b;
    wire [31:0] or_result  = a | b;
    wire [31:0] xor_result = a ^ b;
    wire [31:0] not_result = ~b;

    wire        slt_result_wire; // This is the 1-bit output from our new module
    wire [31:0] slt_result = {31'b0, slt_result_wire};

    wire        is_sub    = (op == `ALU_SUB);
    wire [31:0] b_operand = is_sub ? ~b : b;

    wire [1:0] shift_type = (op == `ALU_SLL) ? 2'b00 :
                           (op == `ALU_SRL) ? 2'b01 :
                           (op == `ALU_SRA) ? 2'b10 : 2'b00;

    // --- Instantiating ALL the units (all run in parallel) ---

     slt32_opt slt_unit (
        .a($signed(a)),
        .b($signed(b)),
        .slt_result(slt_result_wire)
    );

    fast_ksa32 add_sub_unit (
        .a(a),
        .b(b_operand),
        .cin(is_sub),
        .sum(add_result),
        .cout(add_cout)
    );

    comb_mult32x32 mul_unit (
        .a($signed(a)),
        .b($signed(b)),
        .product(mul_result)
    );

    signed_divider32 div_unit(
        .a($signed(a)),
        .b($signed(b)),
        .quotient(div_quotient),
        .remainder(div_remainder)
    );

    shifter32_opt shifter_unit (
        .data_in(a),
        .shift_amt(b[4:0]),
        .shift_type(shift_type),
        .data_out(shift_result)
    );

    // --- Combinational MUX to select final result ---
    always @(*) begin
        case (op)
            `ALU_ADD:  y = add_result;
            `ALU_SUB:  y = add_result;
            `ALU_AND:  y = and_result;
            `ALU_OR:   y = or_result;
            `ALU_XOR:  y = xor_result;
            `ALU_SLT:  y = slt_result;
            `ALU_SLL:  y = shift_result;
            `ALU_SRL:  y = shift_result;
            `ALU_SRA:  y = shift_result;
            `ALU_PASS: y = b;
            `ALU_NOT:  y = not_result;
            `ALU_MUL:  y = mul_result[31:0];
            `ALU_DIV:  y = div_quotient;
            `ALU_MOD:  y = div_remainder;
            default:   y = 32'd0;
        endcase
    end

    assign zero = ~|y;
endmodule