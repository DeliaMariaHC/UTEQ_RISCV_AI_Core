/*
 * Project: UTEQ-RISC-V AI Core
 * Module: Integrated RV32E Multicycle Core
 * Authors: Delia Hurtado and Ruben Velazquez
 * Universidad Tecnologica de Queretaro (UTEQ)
 * Mexico, 2026
 *
 * SPDX-License-Identifier: Apache-2.0 
 */

`default_nettype none

module rv32e_core (

    input  wire        clk,
    input  wire        rst_n,
    input  wire        enable,

    // Instruction memory interface
    output wire [31:0] instruction_address,
    output wire        instruction_request,
    input  wire [31:0] instruction_data,
    input  wire        instruction_valid,

    // Data memory interface
    output wire [31:0] memory_address,
    output wire [31:0] memory_write_data,
    output wire [3:0]  memory_write_strobe,
    output wire        memory_read,
    output wire        memory_write,

    input  wire [31:0] memory_read_data,
    input  wire        memory_ready,

    // Processor status
    output wire        halted,
    output wire        instruction_done,
    output wire [2:0]  state_debug

);

    // AI operation encoding

    localparam AI_MACRD = 3'd3;
    localparam AI_RELU  = 3'd4;

    // Program counter

    wire [31:0] pc;
    wire [31:0] pc_plus4;
    wire        pc_write;
    wire        pc_load;
    wire [31:0] pc_target;

    // Instruction register

    reg  [31:0] instruction;
    wire        instruction_load;

    // Instruction decoder

    wire [6:0] opcode;
    wire [2:0] funct3;
    wire [6:0] funct7;

    wire [3:0] rs1;
    wire [3:0] rs2;
    wire [3:0] rd;

    wire [3:0] alu_op;
    wire [2:0] imm_type;
    wire [2:0] ai_op;

    wire reg_write;
    wire alu_src_imm;
    wire mem_read;
    wire mem_write;
    wire branch;
    wire jump;
    wire jump_reg;
    wire is_lui;
    wire is_auipc;
    wire illegal_instruction;

    // Immediate generator

    wire [31:0] immediate;

    // Register file

    wire [31:0] rs1_data;
    wire [31:0] rs2_data;
    wire        register_write;

    reg  [31:0] writeback_data;

    // Arithmetic logic unit

    wire [31:0] alu_operand_a;
    wire [31:0] alu_operand_b;
    wire [31:0] alu_result;

    wire alu_zero;
    wire alu_negative;

    // Branch logic

    reg branch_taken;

    // MAC accelerator

    wire mac_start;
    wire mac_clear;
    wire mac_busy;
    wire mac_done;

    reg mac_done_pending;

    wire signed [31:0] mac_accumulator;

    // ReLU accelerator

    wire signed [31:0] relu_result;

    // Memory interface

    reg [31:0] load_result;
    reg [31:0] load_data_register;

    reg [31:0] store_data;
    reg [3:0]  store_strobe;

    wire [31:0] shifted_read_data;

    wire memory_misaligned;
    wire instruction_misaligned;
    wire execution_fault;

    // =========================================
    // Program Counter
    // =========================================

    program_counter u_program_counter (
        .clk            (clk),
        .rst_n          (rst_n),
        .enable         (pc_write),
        .load           (pc_load),
        .target_address (pc_target),
        .pc             (pc),
        .pc_plus4       (pc_plus4)
    );

    assign instruction_address = pc;

    // =========================================
    // Instruction Register
    // =========================================

    always @(posedge clk) begin

        if (!rst_n)
            instruction <= 32'd0;

        else if (instruction_load)
            instruction <= instruction_data;

    end

    // =========================================
    // Instruction Decoder
    // =========================================

    instruction_decoder u_instruction_decoder (
        .instruction         (instruction),
        .opcode              (opcode),
        .funct3              (funct3),
        .funct7              (funct7),
        .rs1                 (rs1),
        .rs2                 (rs2),
        .rd                  (rd),
        .alu_op              (alu_op),
        .imm_type            (imm_type),
        .ai_op               (ai_op),
        .reg_write           (reg_write),
        .alu_src_imm         (alu_src_imm),
        .mem_read            (mem_read),
        .mem_write           (mem_write),
        .branch              (branch),
        .jump                (jump),
        .jump_reg            (jump_reg),
        .is_lui              (is_lui),
        .is_auipc            (is_auipc),
        .illegal_instruction (illegal_instruction)
    );

    // =========================================
    // Immediate Generator
    // =========================================

    immediate_generator u_immediate_generator (
        .instruction (instruction),
        .imm_type    (imm_type),
        .immediate   (immediate)
    );

    // =========================================
    // Register File
    // =========================================

    register_file u_register_file (
        .clk          (clk),
        .rst_n        (rst_n),
        .rs1          (rs1),
        .rs2          (rs2),
        .rd           (rd),
        .write_data   (writeback_data),
        .write_enable (register_write),
        .read_data1   (rs1_data),
        .read_data2   (rs2_data)
    );

    // =========================================
    // ALU Operand Selection
    // =========================================

    assign alu_operand_a =
        is_lui   ? 32'd0 :
        is_auipc ? pc :
                   rs1_data;

    assign alu_operand_b =
        (alu_src_imm || is_lui ||
         is_auipc || jump_reg)
        ? immediate
        : rs2_data;

    // =========================================
    // Arithmetic Logic Unit
    // =========================================

    alu u_alu (
        .operand_a (alu_operand_a),
        .operand_b (alu_operand_b),
        .alu_op    (alu_op),
        .result    (alu_result),
        .zero      (alu_zero),
        .negative  (alu_negative)
    );

    // =========================================
    // Branch Evaluation
    // =========================================

    always @(*) begin

        branch_taken = 1'b0;

        if (branch) begin

            case (funct3)

                3'b000:
                    branch_taken = alu_zero;

                3'b001:
                    branch_taken = !alu_zero;

                3'b100:
                    branch_taken = alu_result[0];

                3'b101:
                    branch_taken = !alu_result[0];

                3'b110:
                    branch_taken = alu_result[0];

                3'b111:
                    branch_taken = !alu_result[0];

                default:
                    branch_taken = 1'b0;

            endcase

        end

    end

    assign pc_load =
        jump || jump_reg || branch_taken;

    assign pc_target =
        jump_reg
        ? ((rs1_data + immediate) & 32'hFFFFFFFE)
        : (pc + immediate);

    // =========================================
    // Alignment Verification
    // =========================================

    assign instruction_misaligned =
        pc_load && (pc_target[1:0] != 2'b00);

    assign memory_misaligned =
        (mem_read || mem_write) &&
        (
            ((funct3 == 3'b001 ||
              funct3 == 3'b101) && alu_result[0])
            ||
            ((funct3 == 3'b010) &&
             (alu_result[1:0] != 2'b00))
        );

    assign execution_fault =
        illegal_instruction ||
        instruction_misaligned ||
        memory_misaligned;

    // =========================================
    // INT8 MAC Accelerator
    // =========================================

    mac_unit u_mac_unit (
        .clk         (clk),
        .rst_n       (rst_n),
        .start       (mac_start),
        .clear       (mac_clear),
        .load_bias   (1'b0),
        .operand_a   (rs1_data[7:0]),
        .operand_b   (rs2_data[7:0]),
        .bias        (32'sd0),
        .accumulator (mac_accumulator),
        .busy        (mac_busy),
        .done        (mac_done)
    );

    // Preserve MAC completion during CPU pause.

    always @(posedge clk) begin

        if (!rst_n)
            mac_done_pending <= 1'b0;

        else if (mac_start || instruction_done)
            mac_done_pending <= 1'b0;

        else if (mac_done)
            mac_done_pending <= 1'b1;

    end

    // =========================================
    // ReLU Activation Unit
    // =========================================

    relu_unit u_relu_unit (
        .data_in  (rs1_data),
        .data_out (relu_result)
    );

    // =========================================
    // Memory Address
    // =========================================

    assign memory_address =
        {alu_result[31:2], 2'b00};

    // =========================================
    // Store Data and Byte Enable
    // =========================================

    always @(*) begin

        store_data   = 32'd0;
        store_strobe = 4'b0000;

        case (funct3)

            // SB

            3'b000: begin

                store_data =
                    {24'd0, rs2_data[7:0]}
                    << {alu_result[1:0], 3'b000};

                store_strobe =
                    4'b0001 << alu_result[1:0];

            end

            // SH

            3'b001: begin

                store_data =
                    {16'd0, rs2_data[15:0]}
                    << {alu_result[1:0], 3'b000};

                store_strobe =
                    4'b0011 << alu_result[1:0];

            end

            // SW

            3'b010: begin

                store_data   = rs2_data;
                store_strobe = 4'b1111;

            end

            default: begin

                store_data   = 32'd0;
                store_strobe = 4'b0000;

            end

        endcase

    end

    assign memory_write_data = store_data;

    assign memory_write_strobe =
        memory_write ? store_strobe : 4'b0000;

    // =========================================
    // Load Data and Sign Extension
    // =========================================

    assign shifted_read_data =
        memory_read_data >>
        {alu_result[1:0], 3'b000};

    always @(*) begin

        case (funct3)

            // LB

            3'b000:
                load_result =
                    {{24{shifted_read_data[7]}},
                     shifted_read_data[7:0]};

            // LH

            3'b001:
                load_result =
                    {{16{shifted_read_data[15]}},
                     shifted_read_data[15:0]};

            // LW

            3'b010:
                load_result = memory_read_data;

            // LBU

            3'b100:
                load_result =
                    {24'd0, shifted_read_data[7:0]};

            // LHU

            3'b101:
                load_result =
                    {16'd0, shifted_read_data[15:0]};

            default:
                load_result = 32'd0;

        endcase

    end

    // Preserve memory data until writeback.

    always @(posedge clk) begin

        if (!rst_n)
            load_data_register <= 32'd0;

        else if (memory_read && memory_ready)
            load_data_register <= load_result;

    end

    // =========================================
    // Writeback Multiplexer
    // =========================================

    always @(*) begin

        if (jump || jump_reg)
            writeback_data = pc_plus4;

        else if (mem_read)
            writeback_data = load_data_register;

        else if (ai_op == AI_MACRD)
            writeback_data = mac_accumulator;

        else if (ai_op == AI_RELU)
            writeback_data = relu_result;

        else if (is_lui)
            writeback_data = immediate;

        else
            writeback_data = alu_result;

    end

    // =========================================
    // Multicycle Control Unit
    // =========================================

    control_unit u_control_unit (
        .clk                 (clk),
        .rst_n               (rst_n),
        .enable              (enable),
        .instruction_valid   (instruction_valid),
        .illegal_instruction (execution_fault),
        .reg_write           (reg_write),
        .mem_read            (mem_read),
        .mem_write           (mem_write),
        .ai_op               (ai_op),
        .mem_ready           (memory_ready),
        .mac_busy            (mac_busy),
        .mac_done            (mac_done ||
                              mac_done_pending),

        .instruction_request (instruction_request),
        .instruction_load    (instruction_load),
        .pc_write            (pc_write),
        .register_write      (register_write),
        .memory_read         (memory_read),
        .memory_write        (memory_write),
        .mac_start           (mac_start),
        .mac_clear           (mac_clear),
        .halted              (halted),
        .instruction_done    (instruction_done),
        .state_debug         (state_debug)
    );

endmodule

`default_nettype wire
