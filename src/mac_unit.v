
/*
 * Project: UTEQ-RISC-V AI Core
 * Module: Sequential INT8 MAC Accelerator
 * Authors: Delia Hurtado and Ruben Velazquez
 * Universidad Tecnologica de Queretaro (UTEQ)
 * Mexico, 2026
 *
 * SPDX-License-Identifier: Apache-2.0
 */

`default_nettype none

module mac_unit (
    input  wire               clk,
    input  wire               rst_n,

    input  wire               start,
    input  wire               clear,
    input  wire               load_bias,

    input  wire signed [7:0]  operand_a,
    input  wire signed [7:0]  operand_b,
    input  wire signed [31:0] bias,

    output reg  signed [31:0] accumulator,
    output reg                busy,
    output reg                done
);

    reg [15:0] multiplicand;
    reg [7:0]  multiplier;
    reg [15:0] partial_product;
    reg [2:0]  count;
    reg        negative;

    wire [7:0] abs_a;
    wire [7:0] abs_b;

    assign abs_a = operand_a[7]
                 ? (~operand_a + 8'd1)
                 : operand_a;

    assign abs_b = operand_b[7]
                 ? (~operand_b + 8'd1)
                 : operand_b;

    wire [15:0] next_product;

    assign next_product =
        partial_product +
        (multiplier[0] ? multiplicand : 16'd0);

    wire signed [31:0] signed_product;

    assign signed_product = negative
        ? -$signed({16'b0, next_product})
        :  $signed({16'b0, next_product});

    always @(posedge clk) begin

        if (!rst_n) begin

            accumulator     <= 32'sd0;
            multiplicand    <= 16'd0;
            multiplier      <= 8'd0;
            partial_product <= 16'd0;
            count           <= 3'd0;
            negative        <= 1'b0;
            busy            <= 1'b0;
            done            <= 1'b0;

        end else begin

            done <= 1'b0;

            if (busy) begin

                partial_product <= next_product;
                multiplicand <= multiplicand << 1;
                multiplier   <= multiplier >> 1;

                if (count == 3'd7) begin

                    accumulator <=
                        accumulator + signed_product;

                    busy <= 1'b0;
                    done <= 1'b1;

                end else begin

                    count <= count + 3'd1;

                end

            end else if (clear) begin

                accumulator <= 32'sd0;

            end else if (load_bias) begin

                accumulator <= bias;

            end else if (start) begin

                multiplicand    <= {8'b0, abs_a};
                multiplier      <= abs_b;
                partial_product <= 16'd0;
                negative        <= operand_a[7]
                                 ^ operand_b[7];

                count <= 3'd0;
                busy  <= 1'b1;

            end

        end

    end

endmodule

`default_nettype wire
