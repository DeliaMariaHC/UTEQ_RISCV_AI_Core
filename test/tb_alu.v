/*
 * Project: UTEQ-RISC-V AI Core
 * Testbench: 32-bit ALU verification
 * Authors: Delia Hurtado and Ruben Velazquez
 * Universidad Tecnologica de Queretaro (UTEQ)
 * Mexico, 2026
 *
 * SPDX-License-Identifier: Apache-2.0
 */

`timescale 1ns/1ps
`default_nettype none

module tb_alu;

    reg [31:0] operand_a;
    reg [31:0] operand_b;
    reg [3:0] alu_op;

    wire [31:0] result;
    wire zero;
    wire negative;

    integer tests = 0;

    alu dut (
        .operand_a(operand_a),
        .operand_b(operand_b),
        .alu_op(alu_op),
        .result(result),
        .zero(zero),
        .negative(negative)
    );

    task check_alu;

        input [3:0] op;
        input [31:0] a;
        input [31:0] b;
        input [31:0] expected;

        begin

            alu_op = op;
            operand_a = a;
            operand_b = b;

            #10;

            if (result !== expected)
                $fatal(1,
                    "ALU ERROR: op=%h A=%h B=%h expected=%h got=%h",
                    op, a, b, expected, result);

            if (zero !== (expected == 32'd0))
                $fatal(1, "ZERO FLAG ERROR");

            if (negative !== expected[31])
                $fatal(1, "NEGATIVE FLAG ERROR");

            tests = tests + 1;

            $display(
                "PASS %0d: OP=%h A=%h B=%h RESULT=%h Z=%b N=%b",
                tests, op, a, b, result, zero, negative
            );

        end

    endtask

    initial begin

        $dumpfile("alu.vcd");
        $dumpvars(0, tb_alu);

        // ADD

        check_alu(4'h0, 32'd10, 32'd20, 32'd30);
        check_alu(4'h0, 32'hFFFFFFFF, 32'd1, 32'd0);
        check_alu(4'h0, 32'h7FFFFFFF, 32'd1, 32'h80000000);

        // SUB

        check_alu(4'h1, 32'd20, 32'd10, 32'd10);
        check_alu(4'h1, 32'd10, 32'd20, 32'hFFFFFFF6);
        check_alu(4'h1, 32'd25, 32'd25, 32'd0);
        check_alu(4'h1, 32'h80000000, 32'd1, 32'h7FFFFFFF);

        // AND

        check_alu(4'h2, 32'hAAAAAAAA,
                        32'h55555555, 32'h00000000);

        check_alu(4'h2, 32'hFFFFFFFF,
                        32'h12345678, 32'h12345678);

        // OR

        check_alu(4'h3, 32'hAAAAAAAA,
                        32'h55555555, 32'hFFFFFFFF);

        check_alu(4'h3, 32'h00000000,
                        32'h12345678, 32'h12345678);

        // XOR

        check_alu(4'h4, 32'hAAAAAAAA,
                        32'h55555555, 32'hFFFFFFFF);

        check_alu(4'h4, 32'h12345678,
                        32'h12345678, 32'h00000000);

        // SLL

        check_alu(4'h5, 32'd1, 32'd4, 32'd16);
        check_alu(4'h5, 32'd1, 32'd31, 32'h80000000);
        check_alu(4'h5, 32'd1, 32'd32, 32'd1);
        check_alu(4'h5, 32'h12345678, 32'd0, 32'h12345678);

        // SRL

        check_alu(4'h6, 32'h80000000,
                        32'd1, 32'h40000000);

        check_alu(4'h6, 32'hFFFFFFFF,
                        32'd31, 32'd1);

        check_alu(4'h6, 32'h80000000,
                        32'd32, 32'h80000000);

        // SRA

        check_alu(4'h7, 32'h80000000,
                        32'd1, 32'hC0000000);

        check_alu(4'h7, 32'h80000000,
                        32'd31, 32'hFFFFFFFF);

        check_alu(4'h7, 32'h40000000,
                        32'd1, 32'h20000000);

        // SLT: signed comparison

        check_alu(4'h8, 32'hFFFFFFFF, 32'd1, 32'd1);
        check_alu(4'h8, 32'd1, 32'hFFFFFFFF, 32'd0);
        check_alu(4'h8, 32'd5, 32'd5, 32'd0);
        check_alu(4'h8, 32'h80000000, 32'h7FFFFFFF, 32'd1);

        // SLTU: unsigned comparison

        check_alu(4'h9, 32'hFFFFFFFF, 32'd1, 32'd0);
        check_alu(4'h9, 32'd1, 32'hFFFFFFFF, 32'd1);
        check_alu(4'h9, 32'd5, 32'd5, 32'd0);
        check_alu(4'h9, 32'd0, 32'hFFFFFFFF, 32'd1);

        // Unsupported internal operation codes

        check_alu(4'hA, 32'd10, 32'd20, 32'd0);
        check_alu(4'hB, 32'd10, 32'd20, 32'd0);
        check_alu(4'hC, 32'd10, 32'd20, 32'd0);
        check_alu(4'hD, 32'd10, 32'd20, 32'd0);
        check_alu(4'hE, 32'd10, 32'd20, 32'd0);
        check_alu(4'hF, 32'd10, 32'd20, 32'd0);

        $display("---------------------------");
        $display("ALL %0d ALU CHECKS PASSED", tests);
        $display("UTEQ RV32E ALU verification");
        $display("---------------------------");

        $finish;

    end

    initial begin
        #100000;
        $fatal(1, "ALU simulation timeout");
    end

endmodule

`default_nettype wire
