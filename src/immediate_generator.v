/*
 * Project: UTEQ-RISC-V AI Core
 * Module: RV32E Immediate Generator
 * Authors: Delia Hurtado and Ruben Velazquez
 * Universidad Tecnologica de Queretaro (UTEQ)
 * Mexico, 2026
 *
 * SPDX-License-Identifier: Apache-2.0
 */

`default_nettype none

module immediate_generator (
    input  wire [31:0] instruction,
    input  wire [2:0]  imm_type,

    output reg  [31:0] immediate
);

    localparam IMM_I = 3'b000;
    localparam IMM_S = 3'b001;
    localparam IMM_B = 3'b010;
    localparam IMM_U = 3'b011;
    localparam IMM_J = 3'b100;

    always @(*) begin

        case (imm_type)

            // I-Type: 12-bit signed immediate
            IMM_I:
                immediate = {
                    {20{instruction[31]}},
                    instruction[31:20]
                };

            // S-Type: Store instructions
            IMM_S:
                immediate = {
                    {20{instruction[31]}},
                    instruction[31:25],
                    instruction[11:7]
                };

            // B-Type: Conditional branches
            IMM_B:
                immediate = {
                    {19{instruction[31]}},
                    instruction[31],
                    instruction[7],
                    instruction[30:25],
                    instruction[11:8],
                    1'b0
                };

            // U-Type: Upper immediate
            IMM_U:
                immediate = {
                    instruction[31:12],
                    12'b0
                };

            // J-Type: Jump instructions
            IMM_J:
                immediate = {
                    {11{instruction[31]}},
                    instruction[31],
                    instruction[19:12],
                    instruction[20],
                    instruction[30:21],
                    1'b0
                };

            default:
                immediate = 32'b0;

        endcase

    end

endmodule

`default_nettype wire
