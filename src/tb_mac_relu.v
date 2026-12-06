
/*
 * Project: UTEQ-RISC-V AI Core
 * Testbench: MAC and ReLU verification
 * Authors: Delia Hurtado and Ruben Velazquez
 * Universidad Tecnologica de Queretaro (UTEQ)
 * Mexico, 2026
 *
 * SPDX-License-Identifier: Apache-2.0
 */

`timescale 1ns/1ps
`default_nettype none

module tb_mac_relu;

    reg clk = 0;
    always #5 clk = ~clk;

    reg rst_n;
    reg start;
    reg clear;
    reg load_bias;

    reg signed [7:0] operand_a;
    reg signed [7:0] operand_b;
    reg signed [31:0] bias;

    wire signed [31:0] accumulator;
    wire signed [31:0] relu_out;

    wire busy;
    wire done;

    integer tests = 0;

    mac_unit dut_mac (
        .clk(clk),
        .rst_n(rst_n),
        .start(start),
        .clear(clear),
        .load_bias(load_bias),
        .operand_a(operand_a),
        .operand_b(operand_b),
        .bias(bias),
        .accumulator(accumulator),
        .busy(busy),
        .done(done)
    );

    relu_unit dut_relu (
        .data_in(accumulator),
        .data_out(relu_out)
    );

    task check_result;
        input signed [31:0] expected;
        reg signed [31:0] expected_relu;
        begin

            expected_relu = (expected < 0)
                          ? 32'sd0 : expected;

            if (accumulator !== expected)
                $fatal(1,
                    "MAC ERROR: expected=%0d got=%0d",
                    expected, accumulator);

            if (relu_out !== expected_relu)
                $fatal(1,
                    "ReLU ERROR: expected=%0d got=%0d",
                    expected_relu, relu_out);

            tests = tests + 1;

            $display(
                "PASS %0d: ACC=%0d ReLU=%0d",
                tests, accumulator, relu_out
            );

        end
    endtask

    task clear_accumulator;
        begin
            @(negedge clk);
            clear = 1;
            @(negedge clk);
            clear = 0;
            check_result(32'sd0);
        end
    endtask

    task set_bias;
        input signed [31:0] value;
        begin
            @(negedge clk);
            bias = value;
            load_bias = 1;
            @(negedge clk);
            load_bias = 0;
            check_result(value);
        end
    endtask

    task run_mac;
        input signed [7:0] a;
        input signed [7:0] b;
        input signed [31:0] expected;

        integer cycles;

        begin

            @(negedge clk);

            operand_a = a;
            operand_b = b;
            start = 1;

            @(negedge clk);

            start = 0;

            if (busy !== 1'b1)
                $fatal(1, "MAC did not start");

            cycles = 0;

            while ((done !== 1'b1) &&
                   (cycles < 12)) begin

                @(negedge clk);
                cycles = cycles + 1;

            end

            if (done !== 1'b1)
                $fatal(1, "MAC timeout");

            if (cycles != 8)
                $fatal(1,
                    "Unexpected MAC latency: %0d",
                    cycles);

            if (busy !== 1'b0)
                $fatal(1, "MAC busy after done");

            check_result(expected);

            @(negedge clk);

            if (done !== 1'b0)
                $fatal(1, "Done pulse too long");

        end

    endtask

    initial begin

        $dumpfile("mac_relu.vcd");
        $dumpvars(0, tb_mac_relu);

        rst_n = 0;
        start = 0;
        clear = 0;
        load_bias = 0;

        operand_a = 0;
        operand_b = 0;
        bias = 0;

        repeat (3) @(negedge clk);

        rst_n = 1;

        check_result(32'sd0);

        // Basic signed multiplication

        run_mac(10, 2, 20);
        run_mac(20, -1, 0);
        run_mac(-5, 3, -15);
        run_mac(8, 4, 17);

        // INT8 boundary conditions

        clear_accumulator();
        run_mac(-128, -128, 16384);

        clear_accumulator();
        run_mac(-128, 127, -16256);

        clear_accumulator();
        run_mac(127, 127, 16129);

        // Zero multiplication

        set_bias(100);
        run_mac(0, 127, 100);

        // INT32 ReLU limits

        set_bias(32'sh80000000);
        set_bias(32'sh7fffffff);

        // Modular accumulator overflow

        run_mac(1, 1, 32'sh80000000);

        // Four-input artificial neuron

        set_bias(5);

        run_mac(10, 2, 25);
        run_mac(20, -1, 5);
        run_mac(-5, 3, -10);
        run_mac(8, 4, 22);

        check_result(32'sd22);

        $display("---------------------------");
        $display("ALL %0d CHECKS PASSED", tests);
        $display("UTEQ MAC + ReLU verification");
        $display("---------------------------");

        $finish;

    end

    initial begin
        #100000;
        $fatal(1, "Global simulation timeout");
    end

endmodule

`default_nettype wire
