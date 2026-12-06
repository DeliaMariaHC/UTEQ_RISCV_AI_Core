
/*
 * Project: UTEQ-RISC-V AI Core
 * Module: RV32E Instruction Decoder
 * Authors: Delia Hurtado and Ruben Velazquez
 * Universidad Tecnologica de Queretaro (UTEQ)
 * Mexico, 2026
 *
 * SPDX-License-Identifier: Apache-2.0
 */

`default_nettype none

module instruction_decoder (

    input wire [31:0] instruction,

    output wire [6:0] opcode,
    output wire [2:0] funct3,
    output wire [6:0] funct7,

    output wire [3:0] rs1,
    output wire [3:0] rs2,
    output wire [3:0] rd,

    output reg [3:0] alu_op,
    output reg [2:0] imm_type,
    output reg [2:0] ai_op,

    output reg reg_write,
    output reg alu_src_imm,
    output reg mem_read,
    output reg mem_write,
    output reg branch,
    output reg jump,
    output reg jump_reg,
    output reg is_lui,
    output reg is_auipc,
    output reg illegal_instruction

);

    // Instruction fields

    assign opcode = instruction[6:0];
    assign funct3 = instruction[14:12];
    assign funct7 = instruction[31:25];

    assign rs1 = instruction[18:15];
    assign rs2 = instruction[23:20];
    assign rd  = instruction[10:7];

    // RV32E register validation

    wire invalid_rs1 = instruction[19];
    wire invalid_rs2 = instruction[24];
    wire invalid_rd  = instruction[11];

    // ALU operations: compatible with alu.v

    localparam ALU_ADD  = 4'h0;
    localparam ALU_SUB  = 4'h1;
    localparam ALU_AND  = 4'h2;
    localparam ALU_OR   = 4'h3;
    localparam ALU_XOR  = 4'h4;
    localparam ALU_SLL  = 4'h5;
    localparam ALU_SRL  = 4'h6;
    localparam ALU_SRA  = 4'h7;
    localparam ALU_SLT  = 4'h8;
    localparam ALU_SLTU = 4'h9;

    // Immediate formats

    localparam IMM_NONE = 3'd0;
    localparam IMM_I    = 3'd1;
    localparam IMM_S    = 3'd2;
    localparam IMM_B    = 3'd3;
    localparam IMM_U    = 3'd4;
    localparam IMM_J    = 3'd5;

    // AI accelerator operations

    localparam AI_NONE   = 3'd0;
    localparam AI_MAC    = 3'd1;
    localparam AI_MACCLR = 3'd2;
    localparam AI_MACRD  = 3'd3;
    localparam AI_RELU   = 3'd4;

    // RISC-V opcodes

    localparam OP_REG    = 7'b0110011;
    localparam OP_IMM    = 7'b0010011;
    localparam OP_LOAD   = 7'b0000011;
    localparam OP_STORE  = 7'b0100011;
    localparam OP_BRANCH = 7'b1100011;
    localparam OP_JAL    = 7'b1101111;
    localparam OP_JALR   = 7'b1100111;
    localparam OP_LUI    = 7'b0110111;
    localparam OP_AUIPC  = 7'b0010111;
    localparam OP_CUSTOM = 7'b0001011;

    always @(*) begin

        // Safe default values

        alu_op              = ALU_ADD;
        imm_type            = IMM_NONE;
        ai_op               = AI_NONE;

        reg_write           = 1'b0;
        alu_src_imm         = 1'b0;
        mem_read            = 1'b0;
        mem_write           = 1'b0;
        branch              = 1'b0;
        jump                = 1'b0;
        jump_reg            = 1'b0;
        is_lui              = 1'b0;
        is_auipc            = 1'b0;
        illegal_instruction = 1'b0;

        case (opcode)

            // Register-register operations

            OP_REG: begin

                reg_write = 1'b1;

                if (invalid_rs1 ||
                    invalid_rs2 ||
                    invalid_rd)
                    illegal_instruction = 1'b1;

                case (funct3)

                    3'b000: begin
                        case (funct7)
                            7'b0000000: alu_op = ALU_ADD;
                            7'b0100000: alu_op = ALU_SUB;
                            default:
                                illegal_instruction = 1'b1;
                        endcase
                    end

                    3'b001: alu_op = ALU_SLL;
                    3'b010: alu_op = ALU_SLT;
                    3'b011: alu_op = ALU_SLTU;
                    3'b100: alu_op = ALU_XOR;

                    3'b101: begin
                        case (funct7)
                            7'b0000000: alu_op = ALU_SRL;
                            7'b0100000: alu_op = ALU_SRA;
                            default:
                                illegal_instruction = 1'b1;
                        endcase
                    end

                    3'b110: alu_op = ALU_OR;
                    3'b111: alu_op = ALU_AND;

                    default:
                        illegal_instruction = 1'b1;

                endcase

                if ((funct3 != 3'b000) &&
                    (funct3 != 3'b101) &&
                    (funct7 != 7'b0000000))
                    illegal_instruction = 1'b1;

            end

            // Register-immediate operations

            OP_IMM: begin

                reg_write   = 1'b1;
                alu_src_imm = 1'b1;
                imm_type    = IMM_I;

                if (invalid_rs1 || invalid_rd)
                    illegal_instruction = 1'b1;

                case (funct3)

                    3'b000: alu_op = ALU_ADD;
                    3'b010: alu_op = ALU_SLT;
                    3'b011: alu_op = ALU_SLTU;
                    3'b100: alu_op = ALU_XOR;
                    3'b110: alu_op = ALU_OR;
                    3'b111: alu_op = ALU_AND;

                    3'b001: begin
                        alu_op = ALU_SLL;

                        if (funct7 != 7'b0000000)
                            illegal_instruction = 1'b1;
                    end

                    3'b101: begin
                        case (funct7)
                            7'b0000000: alu_op = ALU_SRL;
                            7'b0100000: alu_op = ALU_SRA;
                            default:
                                illegal_instruction = 1'b1;
                        endcase
                    end

                    default:
                        illegal_instruction = 1'b1;

                endcase

            end

            // Memory loads

            OP_LOAD: begin

                reg_write   = 1'b1;
                mem_read    = 1'b1;
                alu_src_imm = 1'b1;
                imm_type    = IMM_I;
                alu_op      = ALU_ADD;

                if (invalid_rs1 || invalid_rd)
                    illegal_instruction = 1'b1;

                case (funct3)
                    3'b000,
                    3'b001,
                    3'b010,
                    3'b100,
                    3'b101: begin end

                    default:
                        illegal_instruction = 1'b1;
                endcase

            end

            // Memory stores

            OP_STORE: begin

                mem_write   = 1'b1;
                alu_src_imm = 1'b1;
                imm_type    = IMM_S;
                alu_op      = ALU_ADD;

                if (invalid_rs1 || invalid_rs2)
                    illegal_instruction = 1'b1;

                case (funct3)
                    3'b000,
                    3'b001,
                    3'b010: begin end

                    default:
                        illegal_instruction = 1'b1;
                endcase

            end

            // Conditional branches

            OP_BRANCH: begin

                branch   = 1'b1;
                imm_type = IMM_B;

                if (invalid_rs1 || invalid_rs2)
                    illegal_instruction = 1'b1;

                case (funct3)

                    3'b000,
                    3'b001: alu_op = ALU_SUB;

                    3'b100,
                    3'b101: alu_op = ALU_SLT;

                    3'b110,
                    3'b111: alu_op = ALU_SLTU;

                    default:
                        illegal_instruction = 1'b1;

                endcase

            end

            // Jump and link

            OP_JAL: begin

                reg_write = 1'b1;
                jump      = 1'b1;
                imm_type  = IMM_J;

                if (invalid_rd)
                    illegal_instruction = 1'b1;

            end

            // Jump and link register

            OP_JALR: begin

                reg_write   = 1'b1;
                jump        = 1'b1;
                jump_reg    = 1'b1;
                alu_src_imm = 1'b1;
                imm_type    = IMM_I;

                if (invalid_rs1 ||
                    invalid_rd ||
                    funct3 != 3'b000)
                    illegal_instruction = 1'b1;

            end

            // Load upper immediate

            OP_LUI: begin

                reg_write   = 1'b1;
                alu_src_imm = 1'b1;
                imm_type    = IMM_U;
                is_lui      = 1'b1;

                if (invalid_rd)
                    illegal_instruction = 1'b1;

            end

            // Add upper immediate to PC

            OP_AUIPC: begin

                reg_write   = 1'b1;
                alu_src_imm = 1'b1;
                imm_type    = IMM_U;
                is_auipc    = 1'b1;

                if (invalid_rd)
                    illegal_instruction = 1'b1;

            end

            // UTEQ custom AI extension

            OP_CUSTOM: begin

                if (funct7 != 7'b0000000)
                    illegal_instruction = 1'b1;

                case (funct3)

                    // MAC: ACC = ACC + rs1[7:0]*rs2[7:0]

                    3'b000: begin

                        ai_op = AI_MAC;

                        if (invalid_rs1 ||
                            invalid_rs2 ||
                            instruction[11:7] != 5'd0)
                            illegal_instruction = 1'b1;

                    end

                    // MACCLR: ACC = 0

                    3'b001: begin

                        ai_op = AI_MACCLR;

                        if (instruction[24:15] != 10'd0 ||
                            instruction[11:7] != 5'd0)
                            illegal_instruction = 1'b1;

                    end

                    // MACRD: rd = ACC

                    3'b010: begin

                        ai_op     = AI_MACRD;
                        reg_write = 1'b1;

                        if (invalid_rd ||
                            instruction[24:15] != 10'd0)
                            illegal_instruction = 1'b1;

                    end

                    // RELU: rd = max(0, signed(rs1))

                    3'b011: begin

                        ai_op     = AI_RELU;
                        reg_write = 1'b1;

                        if (invalid_rs1 ||
                            invalid_rd ||
                            instruction[24:20] != 5'd0)
                            illegal_instruction = 1'b1;

                    end

                    default:
                        illegal_instruction = 1'b1;

                endcase

            end

            default:
                illegal_instruction = 1'b1;

        endcase

        // Suppress side effects of illegal instructions

        if (illegal_instruction) begin

            reg_write   = 1'b0;
            mem_read    = 1'b0;
            mem_write   = 1'b0;
            branch      = 1'b0;
            jump        = 1'b0;
            jump_reg    = 1'b0;
            alu_src_imm = 1'b0;
            is_lui      = 1'b0;
            is_auipc    = 1'b0;
            ai_op       = AI_NONE;
            imm_type    = IMM_NONE;
            alu_op      = ALU_ADD;

        end

    end

endmodule

`default_nettype wire
