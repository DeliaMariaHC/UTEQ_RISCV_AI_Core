/*
 * Project: UTEQ-RISC-V AI Core
 * Module: RV32E Register File
 * Authors: Delia Hurtado and Ruben Velazquez
 * Universidad Tecnologica de Queretaro (UTEQ)
 * Mexico, 2026
 *
 * SPDX-License-Identifier: Apache-2.0
 */

`default_nettype none

module register_file (

    input  wire        clk,
    input  wire        rst_n,

    // Read addresses
    input  wire [3:0]  rs1,
    input  wire [3:0]  rs2,

    // Write interface
    input  wire [3:0]  rd,
    input  wire [31:0] write_data,
    input  wire        write_enable,

    // Read outputs
    output wire [31:0] read_data1,
    output wire [31:0] read_data2

);

    // RV32E registers x1 through x15.
    // Register x0 is permanently zero.

    reg [31:0] registers [1:15];

    integer i;

    // Synchronous reset and write operation

    always @(posedge clk) begin

        if (!rst_n) begin

            for (i = 1; i < 16; i = i + 1)
                registers[i] <= 32'd0;

        end else if (write_enable && (rd != 4'd0)) begin

            registers[rd] <= write_data;

        end

    end

    // Asynchronous read port 1

    assign read_data1 =
        (rs1 == 4'd0) ? 32'd0 : registers[rs1];

    // Asynchronous read port 2

    assign read_data2 =
        (rs2 == 4'd0) ? 32'd0 : registers[rs2];

endmodule

`default_nettype wire
