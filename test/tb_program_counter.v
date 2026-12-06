/*
 * Project: UTEQ-RISC-V AI Core
 * Testbench: 32-bit Program Counter verification
 * Authors: Delia Hurtado and Ruben Velazquez
 * Universidad Tecnologica de Queretaro (UTEQ)
 * Mexico, 2026
 *
 * SPDX-License-Identifier: Apache-2.0
 */

`timescale 1ns/1ps
`default_nettype none

module tb_program_counter;

    reg clk = 0;
    reg rst_n;
    reg enable;
    reg load;

    reg [31:0] target_address;

    wire [31:0] pc;
    wire [31:0] pc_plus4;

    integer checks = 0;
    integer errors = 0;

    program_counter dut (
        .clk(clk),
        .rst_n(rst_n),
        .enable(enable),
        .load(load),
        .target_address(target_address),
        .pc(pc),
        .pc_plus4(pc_plus4)
    );

    always #5 clk = ~clk;

    task check_pc;

        input [31:0] expected_pc;
        input [255:0] description;

        begin

            checks = checks + 1;

            if (pc !== expected_pc) begin

                errors = errors + 1;

                $display(
                    "FAIL: %0s PC=%h Expected=%h",
                    description,
                    pc,
                    expected_pc
                );

            end else begin

                $display(
                    "PASS: %0s PC=%h",
                    description,
                    pc
                );

            end

            checks = checks + 1;

            if (pc_plus4 !== (expected_pc + 32'd4)) begin

                errors = errors + 1;

                $display(
                    "FAIL: PC+4=%h Expected=%h",
                    pc_plus4,
                    expected_pc + 32'd4
                );

            end else begin

                $display(
                    "PASS: PC+4=%h",
                    pc_plus4
                );

            end

        end

    endtask

    task step;

        input reset_value;
        input enable_value;
        input load_value;

        input [31:0] address_value;
        input [31:0] expected_pc;
        input [255:0] description;

        begin

            @(negedge clk);

            rst_n = reset_value;
            enable = enable_value;
            load = load_value;
            target_address = address_value;

            @(posedge clk);
            #1;

            check_pc(expected_pc, description);

        end

    endtask

    initial begin

        $dumpfile("program_counter.vcd");
        $dumpvars(0, tb_program_counter);

        rst_n = 0;
        enable = 0;
        load = 0;
        target_address = 0;

        // Test 1: Initial reset

        step(
            0, 0, 0,
            32'h00000000,
            32'h00000000,
            "Initial reset"
        );

        // Test 2: First increment

        step(
            1, 1, 0,
            32'h00000000,
            32'h00000004,
            "First increment"
        );

        // Test 3: Second increment

        step(
            1, 1, 0,
            32'h00000000,
            32'h00000008,
            "Second increment"
        );

        // Test 4: Stall

        step(
            1, 0, 0,
            32'h00000000,
            32'h00000008,
            "Stall"
        );

        // Test 5: Resume execution

        step(
            1, 1, 0,
            32'h00000000,
            32'h0000000C,
            "Resume execution"
        );

        // Test 6: Forward jump

        step(
            1, 1, 1,
            32'h00000100,
            32'h00000100,
            "Forward jump"
        );

        // Test 7: Increment after jump

        step(
            1, 1, 0,
            32'h00000000,
            32'h00000104,
            "Increment after jump"
        );

        // Test 8: Backward jump

        step(
            1, 1, 1,
            32'h00000020,
            32'h00000020,
            "Backward jump"
        );

        // Test 9: Disabled jump

        step(
            1, 0, 1,
            32'h00000200,
            32'h00000020,
            "Disabled jump"
        );

        // Test 10: Reset priority

        step(
            0, 1, 1,
            32'h12345678,
            32'h00000000,
            "Reset priority"
        );

        // Test 11: Maximum aligned address

        step(
            1, 1, 1,
            32'hFFFFFFFC,
            32'hFFFFFFFC,
            "Maximum aligned address"
        );

        // Test 12: Address wraparound

        step(
            1, 1, 0,
            32'h00000000,
            32'h00000000,
            "Address wraparound"
        );

        $display("--------------------------------");
        $display("Total checks: %0d", checks);
        $display("Total errors: %0d", errors);
        $display("--------------------------------");

        if ((errors == 0) && (checks == 24)) begin

            $display("ALL 24 PROGRAM COUNTER CHECKS PASSED");

            $finish;

        end else begin

            $fatal(1, "PROGRAM COUNTER VERIFICATION FAILED");

        end

    end

    initial begin

        #10000;
        $fatal(1, "SIMULATION TIMEOUT");

    end

endmodule

`default_nettype wire
