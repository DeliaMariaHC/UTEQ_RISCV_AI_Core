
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

    // Encoding compatible with instruction_decoder.v

    localparam IMM_NONE = 3'd0;
    localparam IMM_I    = 3'd1;
    localparam IMM_S    = 3'd2;
    localparam IMM_B    = 3'd3;
    localparam IMM_U    = 3'd4;
    localparam IMM_J    = 3'd5;

    always @(*) begin

        case (imm_type)

            IMM_NONE:
                immediate = 32'd0;

            // I-Type
            IMM_I:
                immediate = {
                    {20{instruction[31]}},
                    instruction[31:20]
                };

            // S-Type
            IMM_S:
                immediate = {
                    {20{instruction[31]}},
                    instruction[31:25],
                    instruction[11:7]
                };

            // B-Type
            IMM_B:
                immediate = {
                    {19{instruction[31]}},
                    instruction[31],
                    instruction[7],
                    instruction[30:25],
                    instruction[11:8],
                    1'b0
                };

            // U-Type
            IMM_U:
                immediate = {
                    instruction[31:12],
                    12'b0
                };

            // J-Type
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
                immediate = 32'd0;

        endcase

    end

endmodule

`default_nettype wire
