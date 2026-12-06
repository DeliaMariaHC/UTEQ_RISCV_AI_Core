
/*
 * Project: UTEQ-RISC-V AI Core
 * Module: Control Unit Functional Testbench
 * Authors: Delia Hurtado and Ruben Velazquez
 * Universidad Tecnologica de Queretaro (UTEQ)
 * Mexico, 2026
 *
 * SPDX-License-Identifier: Apache-2.0
 */

`timescale 1ns/1ps
`default_nettype none

module tb_control_unit;

    reg clk;
    reg rst_n;
    reg enable;

    reg instruction_valid;
    reg illegal_instruction;
    reg reg_write;
    reg mem_read;
    reg mem_write;
    reg [2:0] ai_op;

    reg mem_ready;
    reg mac_busy;
    reg mac_done;

    wire instruction_request;
    wire instruction_load;
    wire pc_write;
    wire register_write;
    wire memory_read;
    wire memory_write;
    wire mac_start;
    wire mac_clear;
    wire halted;
    wire instruction_done;
    wire [2:0] state_debug;

    localparam ST_FETCH    = 3'd0;
    localparam ST_EXECUTE  = 3'd1;
    localparam ST_MEMORY   = 3'd2;
    localparam ST_MAC_WAIT = 3'd3;
    localparam ST_COMMIT   = 3'd4;
    localparam ST_HALT     = 3'd5;

    integer tests;

    control_unit dut (
        .clk(clk),
        .rst_n(rst_n),
        .enable(enable),
        .instruction_valid(instruction_valid),
        .illegal_instruction(illegal_instruction),
        .reg_write(reg_write),
        .mem_read(mem_read),
        .mem_write(mem_write),
        .ai_op(ai_op),
        .mem_ready(mem_ready),
        .mac_busy(mac_busy),
        .mac_done(mac_done),
        .instruction_request(instruction_request),
        .instruction_load(instruction_load),
        .pc_write(pc_write),
        .register_write(register_write),
        .memory_read(memory_read),
        .memory_write(memory_write),
        .mac_start(mac_start),
        .mac_clear(mac_clear),
        .halted(halted),
        .instruction_done(instruction_done),
        .state_debug(state_debug)
    );

    initial clk = 1'b0;

    always #5 clk = ~clk;

    task tick;
        begin
            @(posedge clk);
            #1;
        end
    endtask

    task check;
        input condition;
        input [8*100-1:0] message;
        begin
            tests = tests + 1;

            if (condition !== 1'b1) begin
                $display("FAIL: %0s", message);
                $fatal(1, "Control unit verification failed");
            end

            $display("PASS: %0s", message);
        end
    endtask

    task clear_inputs;
        begin
            instruction_valid   = 0;
            illegal_instruction = 0;
            reg_write           = 0;
            mem_read            = 0;
            mem_write           = 0;
            ai_op               = 0;
            mem_ready           = 0;
            mac_busy            = 0;
            mac_done            = 0;
        end
    endtask

    task fetch_instruction;
        begin
            instruction_valid = 1;
            #1;

            check(instruction_load,
                  "Instruction load asserted");

            tick;

            instruction_valid = 0;
            #1;

            check(state_debug == ST_EXECUTE,
                  "Transition to EXECUTE");
        end
    endtask

    task finish_instruction;
        begin
            check(state_debug == ST_COMMIT,
                  "Transition to COMMIT");

            check(pc_write && instruction_done,
                  "PC update and instruction completion");

            tick;

            check(state_debug == ST_FETCH,
                  "Return to FETCH");

            clear_inputs;
            #1;
        end
    endtask

    initial begin

        $dumpfile("control_unit.vcd");
        $dumpvars(0, tb_control_unit);

        tests = 0;
        rst_n = 0;
        enable = 1;

        clear_inputs;

        // TEST 1: Reset

        tick;

        check(state_debug == ST_FETCH,
              "Reset initializes FETCH");

        check(!pc_write && !register_write,
              "Reset suppresses write operations");

        rst_n = 1;
        #1;

        check(instruction_request,
              "Instruction request after reset");

        tick;

        check(state_debug == ST_FETCH,
              "Wait for valid instruction");

        // TEST 2: Arithmetic instruction

        reg_write = 1;

        fetch_instruction;

        tick;

        check(register_write,
              "Arithmetic register write");

        finish_instruction;

        // TEST 3: Memory load

        mem_read = 1;
        reg_write = 1;

        fetch_instruction;

        tick;

        check(state_debug == ST_MEMORY,
              "LOAD enters MEMORY");

        check(memory_read && !memory_write,
              "Memory read asserted");

        tick;

        check(state_debug == ST_MEMORY,
              "LOAD waits for memory ready");

        check(!register_write && !pc_write,
              "No commit while memory is waiting");

        mem_ready = 1;

        tick;

        check(register_write,
              "LOAD register write");

        finish_instruction;

        // TEST 4: Memory store

        mem_write = 1;

        fetch_instruction;

        tick;

        check(state_debug == ST_MEMORY,
              "STORE enters MEMORY");

        check(memory_write && !memory_read,
              "Memory write asserted");

        tick;

        check(state_debug == ST_MEMORY,
              "STORE waits for memory ready");

        mem_ready = 1;

        tick;

        check(!register_write,
              "STORE does not write register");

        finish_instruction;

        // TEST 5: MAC accelerator

        ai_op = 3'd1;
        mac_busy = 1;

        fetch_instruction;

        check(!mac_start,
              "MAC start blocked while busy");

        tick;

        check(state_debug == ST_EXECUTE,
              "Wait for MAC availability");

        mac_busy = 0;
        #1;

        check(mac_start,
              "MAC start asserted");

        tick;

        mac_busy = 1;
        #1;

        check(state_debug == ST_MAC_WAIT,
              "Transition to MAC_WAIT");

        check(!mac_start,
              "MAC start is not repeated");

        tick;

        check(state_debug == ST_MAC_WAIT,
              "Wait for MAC completion");

        check(!pc_write && !instruction_done,
              "No commit before MAC completion");

        mac_busy = 0;
        mac_done = 1;

        tick;

        finish_instruction;

        // TEST 6: MAC accumulator clear

        ai_op = 3'd2;
        mac_busy = 1;

        fetch_instruction;

        check(!mac_clear,
              "MAC clear blocked while busy");

        tick;

        check(state_debug == ST_EXECUTE,
              "MACCLR waits for availability");

        mac_busy = 0;
        #1;

        check(mac_clear,
              "MAC accumulator clear asserted");

        tick;

        check(!mac_clear,
              "MAC clear is not repeated");

        finish_instruction;

        // TEST 7: MAC accumulator read

        ai_op = 3'd3;
        reg_write = 1;

        fetch_instruction;

        tick;

        check(register_write,
              "MACRD register write");

        finish_instruction;

        // TEST 8: ReLU

        ai_op = 3'd4;
        reg_write = 1;

        fetch_instruction;

        tick;

        check(register_write,
              "ReLU register write");

        finish_instruction;

        // TEST 9: Enable control

        enable = 0;
        instruction_valid = 1;
        #1;

        check(!instruction_request &&
              !instruction_load,
              "Disabled processor suppresses fetch");

        tick;

        check(state_debug == ST_FETCH,
              "Disabled processor holds state");

        enable = 1;
        #1;

        check(instruction_request,
              "Processor resumes after enable");

        clear_inputs;
        #1;

        // TEST 10: Illegal instruction

        illegal_instruction = 1;
        reg_write = 1;
        mem_write = 1;
        ai_op = 3'd1;

        fetch_instruction;

        check(!mac_start && !memory_write,
              "Illegal instruction suppresses execution");

        tick;

        check(state_debug == ST_HALT,
              "Illegal instruction enters HALT");

        check(halted,
              "Halted status asserted");

        check(!register_write &&
              !memory_write &&
              !pc_write &&
              !mac_start &&
              !mac_clear,
              "HALT suppresses side effects");

        tick;

        check(state_debug == ST_HALT,
              "HALT state remains stable");

        // TEST 11: Reset recovery

        clear_inputs;

        rst_n = 0;

        tick;

        check(state_debug == ST_FETCH,
              "Reset recovers from HALT");

        rst_n = 1;
        #1;

        check(!halted && instruction_request,
              "Processor resumes normal operation");

        $display("--------------------------------");
        $display("UTEQ CONTROL UNIT VERIFICATION");
        $display("Total checks passed: %0d", tests);
        $display("ALL CONTROL UNIT TESTS PASSED");
        $display("--------------------------------");

        $finish;

    end

    // Simulation watchdog

    initial begin
        #10000;
        $fatal(1, "Simulation timeout");
    end

endmodule

`default_nettype wire
