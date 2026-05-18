`timescale 1ns/1ps
// `include "decode.vh"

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

module alu_tb;

    // --- Inputs ---
    reg  [31:0] a_in;
    reg  [31:0] b_in;
    reg  [3:0]  op_in;

    // --- Outputs ---
    wire [31:0] y_out;
    wire        zero_out;

    // --- Test Variables ---
    integer     errors;
    integer     test_num;
    reg  [31:0] expected_y;
    reg         expected_zero;

    // --- Instantiate Device Under Test (DUT) ---
    // We connect to the provided alu.v, which includes all sub-modules.
    // Note: This testbench assumes all your .v files (alu.v, kogge_stone, etc.)
    // are compiled together by the simulator.
    alu dut (
        .a(a_in),
        .b(b_in),
        .op(op_in),
        .y(y_out),
        .zero(zero_out)
    );

    // --- Test Task ---
    // Task to simplify running a single test vector
    task check_op;
        input [3:0]  op;
        input [31:0] a;
        input [31:0] b;
        input [31:0] exp_y; // Expected Y
        input        exp_z; // Expected Zero
        input [255:0] test_name;

        begin
            test_num = test_num + 1;
            op_in = op;
            a_in = a;
            b_in = b;
            expected_y = exp_y;
            expected_zero = exp_z;

            #10; // Wait for combinational logic to settle

            if (y_out !== expected_y || zero_out !== expected_zero) begin
                $display("--- TEST %0d FAILED: %s ---", test_num, test_name);
                $display("    Inputs:  op=0x%h, a=%d (0x%h), b=%d (0x%h)", op, a, a, b, b);
                $display("    Expected: y=%d (0x%h), zero=%b", expected_y, expected_y, expected_zero);
                $display("    Actual:   y=%d (0x%h), zero=%b", y_out, y_out, zero_out);
                errors = errors + 1;
            end else begin
                $display("--- TEST %0d PASSED: %s ---", test_num, test_name);
            end
        end
    endtask

    // --- Main Test Sequence ---
    initial begin
        $display("=============================");
        $display("   Starting ALU Testbench    ");
        $display("=============================");
        errors = 0;
        test_num = 0;
        
        // Default inputs
        a_in = 0;
        b_in = 0;
        op_in = `ALU_ADD;
        #10;

        // --- Test Cases ---

        // ADD
        check_op(`ALU_ADD, 10, 5, 15, 0, "ADD: 10 + 5");
        check_op(`ALU_ADD, $signed(-5), 10, 5, 0, "ADD: -5 + 10");
        check_op(`ALU_ADD, $signed(-5), $signed(-10), $signed(-15), 0, "ADD: -5 + -10");
        check_op(`ALU_ADD, 32'h7FFFFFFF, 1, 32'h80000000, 0, "ADD: Overflow");

        // SUB
        check_op(`ALU_SUB, 10, 5, 5, 0, "SUB: 10 - 5");
        check_op(`ALU_SUB, 5, 10, $signed(-5), 0, "SUB: 5 - 10");
        check_op(`ALU_SUB, 10, 10, 0, 1, "SUB: 10 - 10 (Zero)");
        check_op(`ALU_SUB, $signed(-5), 10, $signed(-15), 0, "SUB: -5 - 10");
        check_op(`ALU_SUB, 10, $signed(-5), 15, 0, "SUB: 10 - (-5)");
        check_op(`ALU_SUB, 32'h80000000, 1, 32'h7FFFFFFF, 0, "SUB: Underflow");

        // LOGICAL
        check_op(`ALU_AND, 32'hF0F0F0F0, 32'h0F0F0F0F, 32'h00000000, 1, "AND: Logic (Zero)");
        check_op(`ALU_AND, 32'hFFFF0000, 32'h00FFFF00, 32'h00FF0000, 0, "AND: Logic");
        check_op(`ALU_OR,  32'hF0F0F0F0, 32'h0F0F0F0F, 32'hFFFFFFFF, 0, "OR: Logic");
        check_op(`ALU_XOR, 32'hAAAAAAAA, 32'h55555555, 32'hFFFFFFFF, 0, "XOR: Logic");

        // SLT (Set on Less Than, Signed)
        check_op(`ALU_SLT, 5, 10, 1, 0, "SLT: 5 < 10");
        check_op(`ALU_SLT, 10, 5, 0, 1, "SLT: 10 < 5");
        check_op(`ALU_SLT, 5, 5, 0, 1, "SLT: 5 < 5");
        check_op(`ALU_SLT, $signed(-5), 10, 1, 0, "SLT: -5 < 10");
        check_op(`ALU_SLT, 10, $signed(-5), 0, 1, "SLT: 10 < -5");
        check_op(`ALU_SLT, $signed(-10), $signed(-5), 1, 0, "SLT: -10 < -5");
        check_op(`ALU_SLT, $signed(-5), $signed(-10), 0, 1, "SLT: -5 < -10");

        // SHIFT
        check_op(`ALU_SLL, 32'h0000000F, 4, 32'h000000F0, 0, "SLL: Left 4");
        check_op(`ALU_SLL, 32'h00000001, 31, 32'h80000000, 0, "SLL: Left 31");
        check_op(`ALU_SRL, 32'hF0000000, 4, 32'h0F000000, 0, "SRL: Right Logical 4");
        check_op(`ALU_SRL, 32'h80000000, 1, 32'h40000000, 0, "SRL: Right Logical 1");
        check_op(`ALU_SRA, 32'hF0000000, 4, 32'hFF000000, 0, "SRA: Right Arith 4");
        check_op(`ALU_SRA, 32'h80000000, 1, 32'hC0000000, 0, "SRA: Right Arith 1");

        // PASS / NOT
        check_op(`ALU_PASS, 12345, 67890, 67890, 0, "PASS: B");
        check_op(`ALU_NOT,  12345, 0, 32'hFFFFFFFF, 0, "NOT: B (0)");

        // MULTIPLY (Returns lower 32 bits)
        check_op(`ALU_MUL, 5, 10, 50, 0, "MUL: 5 * 10");
        check_op(`ALU_MUL, $signed(-5), 10, $signed(-50), 0, "MUL: -5 * 10");
        check_op(`ALU_MUL, $signed(-5), $signed(-10), 50, 0, "MUL: -5 * -10");
        check_op(`ALU_MUL, 1000, 2000, 2000000, 0, "MUL: 1000 * 2000");
        check_op(`ALU_MUL, 70000, 70000, 32'h24101100, 0, "MUL: 70k*70k (Overflow)");

        // DIVIDE (Signed)
        check_op(`ALU_DIV, 10, 3, 3, 0, "DIV: 10 / 3");
        check_op(`ALU_DIV, 10, $signed(-3), $signed(-3), 0, "DIV: 10 / -3");
        check_op(`ALU_DIV, $signed(-10), 3, $signed(-3), 0, "DIV: -10 / 3");
        check_op(`ALU_DIV, $signed(-10), $signed(-3), 3, 0, "DIV: -10 / -3");
        check_op(`ALU_DIV, 10, 0, 32'hFFFFFFFF, 0, "DIV: 10 / 0");
        check_op(`ALU_DIV, 0, 5, 0, 1, "DIV: 0 / 5 (Zero)");

        // MODULO (Remainder, follows sign of dividend 'a')
        check_op(`ALU_MOD, 10, 3, 1, 0, "MOD: 10 % 3");
        check_op(`ALU_MOD, 10, $signed(-3), 1, 0, "MOD: 10 % -3");
        check_op(`ALU_MOD, $signed(-10), 3, $signed(-1), 0, "MOD: -10 % 3");
        check_op(`ALU_MOD, $signed(-10), $signed(-3), $signed(-1), 0, "MOD: -10 % -3");
        check_op(`ALU_MOD, 10, 0, 10, 0, "MOD: 10 % 0");

        // --- Test Summary ---
        #20;
        if (errors == 0) begin
            $display("=============================");
            $display("    All %0d tests PASSED!    ", test_num);
            $display("=============================");
        end else begin
            $display("=============================");
            $display("    COMPLETED with %0d ERRORS    ", errors);
            $display("=============================");
        end

        $finish;

    end

endmodule
