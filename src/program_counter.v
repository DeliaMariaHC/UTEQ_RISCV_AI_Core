/*
 * Project: UTEQ-RISC-V AI Core
 * Module: 32-bit Program Counter
 * Authors: Delia Hurtado and Ruben Velazquez
 * Universidad Tecnologica de Queretaro (UTEQ)
 * Mexico, 2026
 *
 * SPDX-License-Identifier: Apache-2.0
 */

`default_nettype none

module program_counter (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        enable,
    input  wire        load,
    input  wire [31:0] target_address,

    output reg  [31:0] pc,
    output wire [31:0] pc_plus4
);

    parameter RESET_VECTOR = 32'h00000000;

    assign pc_plus4 = pc + 32'd4;

    always @(posedge clk) begin

        if (!rst_n)
            pc <= RESET_VECTOR;

        else if (enable) begin

            if (load)
                pc <= target_address;

            else
                pc <= pc_plus4;

        end

    end

endmodule

`default_nettype wire
