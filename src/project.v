/*
 * Project: UTEQ-RISC-V AI Core
 * Module: Tiny Tapeout Top-Level Interface
 * Authors: Delia Hurtado and Ruben Velazquez
 * Universidad Tecnologica de Queretaro (UTEQ)
 * Mexico, 2026
 *
 * SPDX-License-Identifier: Apache-2.0
 */

`default_nettype none

module tt_um_uteq_riscv_ai_core (

    input  wire [7:0] ui_in,
    output wire [7:0] uo_out,

    input  wire [7:0] uio_in,
    output wire [7:0] uio_out,
    output wire [7:0] uio_oe,

    input  wire       ena,
    input  wire       clk,
    input  wire       rst_n

);

    // =========================================
    // External transaction commands
    // =========================================

    localparam CMD_FETCH = 8'h01;
    localparam CMD_READ  = 8'h02;
    localparam CMD_WRITE = 8'h03;

    // =========================================
    // Bus controller states
    // =========================================

    localparam ST_IDLE       = 4'd0;
    localparam ST_COMMAND    = 4'd1;
    localparam ST_ADDRESS    = 4'd2;
    localparam ST_MASK       = 4'd3;
    localparam ST_WRITE_DATA = 4'd4;
    localparam ST_READ_DATA  = 4'd5;
    localparam ST_RESPONSE   = 4'd6;

    reg [3:0] bus_state;

    // =========================================
    // Processor interface
    // =========================================

    wire [31:0] instruction_address;
    wire        instruction_request;

    wire [31:0] instruction_data;
    wire        instruction_valid;

    wire [31:0] memory_address;
    wire [31:0] memory_write_data;
    wire [3:0]  memory_write_strobe;

    wire memory_read;
    wire memory_write;

    wire [31:0] memory_read_data;
    wire        memory_ready;

    wire       halted;
    wire       instruction_done;
    wire [2:0] state_debug;

    // =========================================
    // Transaction registers
    // =========================================

    reg [7:0]  command_register;
    reg [31:0] address_register;
    reg [31:0] write_register;
    reg [31:0] receive_register;
    reg [3:0]  mask_register;

    reg [1:0] byte_index;

    // Four-phase handshake

    reg handshake_release;

    wire ack;
    wire transfer_state;
    wire transfer_valid;
    wire transfer_direction;
    wire byte_complete;

    reg [7:0] transmit_byte;

    assign ack = uio_in[0];

    assign transfer_state =
        (bus_state == ST_COMMAND)    ||
        (bus_state == ST_ADDRESS)    ||
        (bus_state == ST_MASK)       ||
        (bus_state == ST_WRITE_DATA) ||
        (bus_state == ST_READ_DATA);

    assign transfer_valid =
        rst_n &&
        transfer_state &&
        !handshake_release;

    assign transfer_direction =
        transfer_state &&
        (bus_state != ST_READ_DATA);

    assign byte_complete =
        transfer_state &&
        handshake_release &&
        !ack;

    // =========================================
    // Tiny Tapeout physical pins
    // =========================================

    assign uo_out = transmit_byte;

    assign uio_out = {

        state_debug,
        instruction_done,
        halted,
        transfer_direction,
        transfer_valid,
        1'b0

    };

    // uio[0] is input.
    // uio[7:1] are outputs.

    assign uio_oe = 8'b11111110;

    // =========================================
    // Processor response interface
    // =========================================

    assign instruction_data = receive_register;

    assign memory_read_data = receive_register;

    assign instruction_valid =
        (bus_state == ST_RESPONSE) &&
        (command_register == CMD_FETCH);

    assign memory_ready =
        (bus_state == ST_RESPONSE) &&
        (
            (command_register == CMD_READ) ||
            (command_register == CMD_WRITE)
        );

    // =========================================
    // Integrated processor
    // =========================================

    rv32e_core u_core (

        .clk                  (clk),
        .rst_n                (rst_n),
        .enable               (ena),

        .instruction_address  (instruction_address),
        .instruction_request  (instruction_request),
        .instruction_data     (instruction_data),
        .instruction_valid    (instruction_valid),

        .memory_address       (memory_address),
        .memory_write_data    (memory_write_data),
        .memory_write_strobe  (memory_write_strobe),
        .memory_read          (memory_read),
        .memory_write         (memory_write),

        .memory_read_data     (memory_read_data),
        .memory_ready         (memory_ready),

        .halted               (halted),
        .instruction_done     (instruction_done),
        .state_debug          (state_debug)

    );

    // =========================================
    // Transmit byte selection
    // =========================================

    always @(*) begin

        transmit_byte = 8'd0;

        case (bus_state)

            ST_COMMAND:
                transmit_byte = command_register;

            ST_ADDRESS: begin

                case (byte_index)

                    2'd0:
                        transmit_byte =
                            address_register[7:0];

                    2'd1:
                        transmit_byte =
                            address_register[15:8];

                    2'd2:
                        transmit_byte =
                            address_register[23:16];

                    2'd3:
                        transmit_byte =
                            address_register[31:24];

                endcase

            end

            ST_MASK:
                transmit_byte = {4'd0, mask_register};

            ST_WRITE_DATA: begin

                case (byte_index)

                    2'd0:
                        transmit_byte =
                            write_register[7:0];

                    2'd1:
                        transmit_byte =
                            write_register[15:8];

                    2'd2:
                        transmit_byte =
                            write_register[23:16];

                    2'd3:
                        transmit_byte =
                            write_register[31:24];

                endcase

            end

            default:
                transmit_byte = 8'd0;

        endcase

    end

    // =========================================
    // Sequential bus controller
    // =========================================

    always @(posedge clk) begin

        if (!rst_n) begin

            bus_state         <= ST_IDLE;

            command_register  <= 8'd0;
            address_register  <= 32'd0;
            write_register    <= 32'd0;
            receive_register  <= 32'd0;
            mask_register     <= 4'd0;

            byte_index        <= 2'd0;
            handshake_release <= 1'b0;

        end else begin

            // Four-phase handshake controller

            if (transfer_state) begin

                if (!handshake_release && ack) begin

                    handshake_release <= 1'b1;

                    // Capture received data when ACK
                    // acknowledges the active byte.

                    if (bus_state == ST_READ_DATA) begin

                        case (byte_index)

                            2'd0:
                                receive_register[7:0]
                                    <= ui_in;

                            2'd1:
                                receive_register[15:8]
                                    <= ui_in;

                            2'd2:
                                receive_register[23:16]
                                    <= ui_in;

                            2'd3:
                                receive_register[31:24]
                                    <= ui_in;

                        endcase

                    end

                end else if (handshake_release && !ack) begin

                    handshake_release <= 1'b0;

                end

            end else begin

                handshake_release <= 1'b0;

            end

            // Main transaction state machine

            case (bus_state)

                ST_IDLE: begin

                    byte_index <= 2'd0;

                    if (ena && !ack) begin

                        if (instruction_request) begin

                            command_register <= CMD_FETCH;
                            address_register <=
                                instruction_address;

                            receive_register <= 32'd0;

                            bus_state <= ST_COMMAND;

                        end else if (memory_read) begin

                            command_register <= CMD_READ;
                            address_register <=
                                memory_address;

                            receive_register <= 32'd0;

                            bus_state <= ST_COMMAND;

                        end else if (memory_write) begin

                            command_register <= CMD_WRITE;
                            address_register <=
                                memory_address;

                            write_register <=
                                memory_write_data;

                            mask_register <=
                                memory_write_strobe;

                            bus_state <= ST_COMMAND;

                        end

                    end

                end

                ST_COMMAND: begin

                    if (byte_complete) begin

                        byte_index <= 2'd0;
                        bus_state <= ST_ADDRESS;

                    end

                end

                ST_ADDRESS: begin

                    if (byte_complete) begin

                        if (byte_index == 2'd3) begin

                            byte_index <= 2'd0;

                            if (command_register == CMD_WRITE)
                                bus_state <= ST_MASK;

                            else
                                bus_state <= ST_READ_DATA;

                        end else begin

                            byte_index <= byte_index + 2'd1;

                        end

                    end

                end

                ST_MASK: begin

                    if (byte_complete) begin

                        byte_index <= 2'd0;
                        bus_state <= ST_WRITE_DATA;

                    end

                end

                ST_WRITE_DATA: begin

                    if (byte_complete) begin

                        if (byte_index == 2'd3) begin

                            byte_index <= 2'd0;
                            bus_state <= ST_RESPONSE;

                        end else begin

                            byte_index <= byte_index + 2'd1;

                        end

                    end

                end

                ST_READ_DATA: begin

                    if (byte_complete) begin

                        if (byte_index == 2'd3) begin

                            byte_index <= 2'd0;
                            bus_state <= ST_RESPONSE;

                        end else begin

                            byte_index <= byte_index + 2'd1;

                        end

                    end

                end

                ST_RESPONSE: begin

                    // Preserve the response if the
                    // processor is temporarily disabled.

                    if (ena)
                        bus_state <= ST_IDLE;

                end

                default: begin

                    bus_state <= ST_IDLE;

                end

            endcase

        end

    end

    // Unused bidirectional input pins

    wire _unused = &{uio_in[7:1], 1'b0};

endmodule

`default_nettype wire
