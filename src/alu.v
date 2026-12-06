/*
 * Project: UTEQ-RISC-V AI Core
 * Module: 32-bit Arithmetic Logic Unit
 * Authors: Delia Hurtado and Ruben Velazquez
 * Universidad Tecnologica de Queretaro (UTEQ)
 * Mexico, 2026
 *
 * SPDX-License-Identifier: Apache-2.0
 */

`default_nettype none

module alu (
    input  wire [31:0] operand_a,
    input  wire [31:0] operand_b,
    input  wire [3:0]  alu_op,

    output reg  [31:0] result,
    output wire        zero,
    output wire        negative
);

    localparam ALU_ADD  = 4'h0;
    localparam ALU_SUB  = 4'h1;
    localparam ALU_AND  = 4'h2;
    localparam ALU_OR   = 4'h3;
    localparam ALU_XOR  = 4'h4;
    localparam ALU_SLL  = 4'h5;
    localparam ALU_SRL  = 4'h6;
    localparam ALU_SRA  = 4'h7;
    localparam ALU_SLT  = 4'h8;
    localparam ALU_SLTU = 4'h9;

    always @(*) begin

        case (alu_op)

            ALU_ADD:
                result = operand_a + operand_b;

            ALU_SUB:
                result = operand_a - operand_b;

            ALU_AND:
                result = operand_a & operand_b;

            ALU_OR:
                result = operand_a | operand_b;

            ALU_XOR:
                result = operand_a ^ operand_b;

            ALU_SLL:
                result = operand_a << operand_b[4:0];

            ALU_SRL:
                result = operand_a >> operand_b[4:0];

            ALU_SRA:
                result = $signed(operand_a)
                         >>> operand_b[4:0];

            ALU_SLT:
                result = ($signed(operand_a) <
                          $signed(operand_b))
                         ? 32'd1 : 32'd0;

            ALU_SLTU:
                result = (operand_a < operand_b)
                         ? 32'd1 : 32'd0;

            default:
                result = 32'd0;

        endcase

    end

    assign zero = (result == 32'd0);
    assign negative = result[31];

endmodule

`default_nettype wire
