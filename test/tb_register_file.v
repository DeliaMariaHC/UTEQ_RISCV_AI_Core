/*
 * Project: UTEQ-RISC-V AI Core
 * Testbench: RV32E Register File Verification
 * Authors: Delia Hurtado and Ruben Velazquez
 * Universidad Tecnologica de Queretaro (UTEQ)
 * Mexico, 2026
 *
 * SPDX-License-Identifier: Apache-2.0
 */

`timescale 1ns/1ps
`default_nettype none

module tb_register_file;

    reg clk = 0;
    always #5 clk = ~clk;

    reg rst_n;

    reg [3:0] rs1;
    reg [3:0] rs2;
    reg [3:0] rd;

    reg [31:0] write_data;
    reg write_enable;

    wire [31:0] read_data1;
    wire [31:0] read_data2;

    integer checks = 0;
    integer errors = 0;
    integer i;

    reg [31:0] expected [0:15];

    register_file dut (
        .clk(clk),
        .rst_n(rst_n),
        .rs1(rs1),
        .rs2(rs2),
        .rd(rd),
        .write_data(write_data),
        .write_enable(write_enable),
        .read_data1(read_data1),
        .read_data2(read_data2)
    );

    // Write one architectural register

    task write_reg;
        input [3:0] address;
        input [31:0] data;
        input enable;
        begin
            @(negedge clk);
            rd = address;
            write_data = data;
            write_enable = enable;

            @(posedge clk);
            #1;
            write_enable = 0;
        end
    endtask

    // Check both asynchronous read ports

    task check_read;
        input [3:0] address1;
        input [3:0] address2;
        input [31:0] expected1;
        input [31:0] expected2;
        begin
            rs1 = address1;
            rs2 = address2;

            #1;

            checks = checks + 1;

            if ((read_data1 !== expected1) ||
                (read_data2 !== expected2)) begin

                errors = errors + 1;

                $display(
                    "FAIL: x%0d=%h expected=%h, x%0d=%h expected=%h",
                    address1, read_data1, expected1,
                    address2, read_data2, expected2
                );

            end else begin

                $display(
                    "PASS: x%0d=%h, x%0d=%h",
                    address1, read_data1,
                    address2, read_data2
                );

            end
        end
    endtask

    initial begin

        $dumpfile("register_file.vcd");
        $dumpvars(0, tb_register_file);

        rst_n = 0;
        rs1 = 0;
        rs2 = 0;
        rd = 0;
        write_data = 0;
        write_enable = 0;

        for (i = 0; i < 16; i = i + 1)
            expected[i] = 32'd0;

        $display("====================================");
        $display("UTEQ RV32E REGISTER FILE VERIFICATION");
        $display("====================================");

        // TEST 1: Initial reset

        repeat (2) @(posedge clk);
        #1;

        @(negedge clk);
        rst_n = 1;

        for (i = 0; i < 16; i = i + 1)
            check_read(i[3:0], i[3:0], 0, 0);

        // TEST 2: Write registers x1-x15

        for (i = 1; i < 16; i = i + 1) begin

            expected[i] = 32'hA5A50000 + i;

            write_reg(
                i[3:0],
                expected[i],
                1'b1
            );

            check_read(
                i[3:0],
                4'd0,
                expected[i],
                32'd0
            );

        end

        // TEST 3: Independent read ports

        for (i = 0; i < 16; i = i + 1)
            check_read(
                i[3:0],
                4'd15 - i[3:0],
                expected[i],
                expected[15-i]
            );

        // TEST 4: Protect x0

        write_reg(4'd0, 32'hFFFFFFFF, 1'b1);

        check_read(4'd0, 4'd0, 0, 0);

        // TEST 5: Disabled write

        write_reg(4'd5, 32'hDEADBEEF, 1'b0);

        check_read(
            4'd5,
            4'd6,
            expected[5],
            expected[6]
        );

        // TEST 6: Overwrite existing register

        write_reg(4'd7, 32'h12345678, 1'b1);

        expected[7] = 32'h12345678;

        check_read(
            4'd7,
            4'd8,
            expected[7],
            expected[8]
        );

        // TEST 7: Signed boundary patterns

        write_reg(4'd1, 32'h80000000, 1'b1);
        write_reg(4'd2, 32'h7FFFFFFF, 1'b1);

        expected[1] = 32'h80000000;
        expected[2] = 32'h7FFFFFFF;

        check_read(
            4'd1,
            4'd2,
            expected[1],
            expected[2]
        );

        // TEST 8: All ones and all zeros

        write_reg(4'd3, 32'hFFFFFFFF, 1'b1);
        write_reg(4'd4, 32'h00000000, 1'b1);

        expected[3] = 32'hFFFFFFFF;
        expected[4] = 32'h00000000;

        check_read(
            4'd3,
            4'd4,
            expected[3],
            expected[4]
        );

        // TEST 9: Data retention

        repeat (5) @(posedge clk);
        #1;

        for (i = 0; i < 16; i = i + 1)
            check_read(
                i[3:0],
                4'd15 - i[3:0],
                expected[i],
                expected[15-i]
            );

        // TEST 10: Reset priority over write

        @(negedge clk);

        rst_n = 0;
        rd = 4'd9;
        write_data = 32'hFFFFFFFF;
        write_enable = 1;

        @(posedge clk);
        #1;

        write_enable = 0;

        for (i = 0; i < 16; i = i + 1)
            check_read(i[3:0], i[3:0], 0, 0);

        // TEST 11: Recovery after reset

        @(negedge clk);
        rst_n = 1;

        write_reg(4'd15, 32'hCAFEBABE, 1'b1);

        check_read(
            4'd15,
            4'd0,
            32'hCAFEBABE,
            32'd0
        );

        // Final report

        $display("====================================");
        $display("Total checks: %0d", checks);
        $display("Total errors: %0d", errors);

        if (errors == 0) begin

            $display(
                "ALL %0d REGISTER FILE CHECKS PASSED",
                checks
            );

        end else begin

            $fatal(1, "REGISTER FILE VERIFICATION FAILED");

        end

        $display("====================================");

        $finish;

    end

endmodule

`default_nettype wire
