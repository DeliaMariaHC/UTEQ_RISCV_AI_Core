
/*
 * Project: UTEQ-RISC-V AI Core
 * Module: Multicycle Control Unit
 * Authors: Delia Hurtado and Ruben Velazquez
 * Universidad Tecnologica de Queretaro (UTEQ)
 * Mexico, 2026
 *
 * SPDX-License-Identifier: Apache-2.0
 */

`default_nettype none

module control_unit (

    input wire clk,
    input wire rst_n,
    input wire enable,

    // Instruction interface
    input wire instruction_valid,

    // Instruction decoder interface
    input wire illegal_instruction,
    input wire reg_write,
    input wire mem_read,
    input wire mem_write,
    input wire [2:0] ai_op,

    // Memory interface
    input wire mem_ready,

    // AI accelerator interface
    input wire mac_busy,
    input wire mac_done,

    // Datapath control signals
    output reg instruction_request,
    output reg instruction_load,
    output reg pc_write,
    output reg register_write,

    // Memory control signals
    output reg memory_read,
    output reg memory_write,

    // AI accelerator control signals
    output reg mac_start,
    output reg mac_clear,

    // Processor status
    output reg halted,
    output reg instruction_done,
    output wire [2:0] state_debug

);

    // AI operations
    localparam AI_MAC    = 3'd1;
    localparam AI_MACCLR = 3'd2;

    // FSM states
    localparam ST_FETCH    = 3'd0;
    localparam ST_EXECUTE  = 3'd1;
    localparam ST_MEMORY   = 3'd2;
    localparam ST_MAC_WAIT = 3'd3;
    localparam ST_COMMIT   = 3'd4;
    localparam ST_HALT     = 3'd5;

    reg [2:0] state;
    reg [2:0] next_state;

    assign state_debug = state;

    // Sequential state register
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            state <= ST_FETCH;
        else if (enable)
            state <= next_state;
    end

    // Combinational control logic
    always @(*) begin

        next_state          = state;

        instruction_request = 1'b0;
        instruction_load    = 1'b0;
        pc_write            = 1'b0;
        register_write      = 1'b0;

        memory_read         = 1'b0;
        memory_write        = 1'b0;

        mac_start           = 1'b0;
        mac_clear           = 1'b0;

        instruction_done    = 1'b0;
        halted              = (state == ST_HALT);

        if (enable && rst_n) begin

            case (state)

                // Fetch instruction
                ST_FETCH: begin

                    instruction_request = 1'b1;

                    if (instruction_valid) begin
                        instruction_load = 1'b1;
                        next_state = ST_EXECUTE;
                    end

                end

                // Execute decoded instruction
                ST_EXECUTE: begin

                    if (illegal_instruction) begin

                        next_state = ST_HALT;

                    end else if (mem_read || mem_write) begin

                        next_state = ST_MEMORY;

                    end else if (ai_op == AI_MAC) begin

                        if (!mac_busy) begin
                            mac_start = 1'b1;
                            next_state = ST_MAC_WAIT;
                        end

                    end else if (ai_op == AI_MACCLR) begin

                        if (!mac_busy) begin
                            mac_clear = 1'b1;
                            next_state = ST_COMMIT;
                        end

                    end else begin

                        next_state = ST_COMMIT;

                    end

                end

                // Wait for memory transaction
                ST_MEMORY: begin

                    memory_read  = mem_read;
                    memory_write = mem_write;

                    if (mem_ready)
                        next_state = ST_COMMIT;

                end

                // Wait for MAC completion
                ST_MAC_WAIT: begin

                    if (mac_done)
                        next_state = ST_COMMIT;

                end

                // Commit instruction
                ST_COMMIT: begin

                    register_write   = reg_write;
                    pc_write         = 1'b1;
                    instruction_done = 1'b1;

                    next_state = ST_FETCH;

                end

                // Illegal instruction halt
                ST_HALT: begin

                    halted = 1'b1;
                    next_state = ST_HALT;

                end

                default: begin

                    next_state = ST_HALT;

                end

            endcase

        end

    end

endmodule

`default_nettype wire
