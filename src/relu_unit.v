
/*
 * Project: UTEQ-RISC-V AI Core
 * Module: ReLU Activation Unit
 * Authors: Delia Hurtado and Ruben Velazquez
 * Universidad Tecnologica de Queretaro (UTEQ)
 * Mexico, 2026
 *
 * SPDX-License-Identifier: Apache-2.0
 */

`default_nettype none

module relu_unit (
    input  wire signed [31:0] data_in,
    output wire signed [31:0] data_out
);

    // Rectified Linear Unit:
    // ReLU(x) = max(0, x)
    //
    // Negative values are replaced by zero.
    // Positive values remain unchanged.

    assign data_out = data_in[31]
                    ? 32'sd0
                    : data_in;

endmodule

`default_nettype wire
