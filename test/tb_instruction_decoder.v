
/*
 * Project: UTEQ-RISC-V AI Core
 * Testbench: RV32E Instruction Decoder
 * Authors: Delia Hurtado and Ruben Velazquez
 * Universidad Tecnologica de Queretaro (UTEQ)
 * Mexico, 2026
 *
 * SPDX-License-Identifier: Apache-2.0
 */

`timescale 1ns/1ps
`default_nettype none

module tb_instruction_decoder;

    reg [31:0] instruction;

    wire [6:0] opcode;
    wire [2:0] funct3;
    wire [6:0] funct7;

    wire [3:0] rs1, rs2, rd;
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

    integer checks = 0;
    integer errors = 0;

    instruction_decoder dut (
        .instruction(instruction),
        .opcode(opcode),
        .funct3(funct3),
        .funct7(funct7),
        .rs1(rs1),
        .rs2(rs2),
        .rd(rd),
        .alu_op(alu_op),
        .imm_type(imm_type),
        .ai_op(ai_op),
        .reg_write(reg_write),
        .alu_src_imm(alu_src_imm),
        .mem_read(mem_read),
        .mem_write(mem_write),
        .branch(branch),
        .jump(jump),
        .jump_reg(jump_reg),
        .is_lui(is_lui),
        .is_auipc(is_auipc),
        .illegal_instruction(illegal_instruction)
    );

    // Control signal masks

    localparam [8:0] CTRL_NONE  = 9'h000;
    localparam [8:0] CTRL_WRITE = 9'h100;
    localparam [8:0] CTRL_IMM   = 9'h080;
    localparam [8:0] CTRL_LOAD  = 9'h040;
    localparam [8:0] CTRL_STORE = 9'h020;
    localparam [8:0] CTRL_BR    = 9'h010;
    localparam [8:0] CTRL_JUMP  = 9'h008;
    localparam [8:0] CTRL_JREG  = 9'h004;
    localparam [8:0] CTRL_LUI   = 9'h002;
    localparam [8:0] CTRL_AUIPC = 9'h001;

    wire [8:0] controls = {
        reg_write,
        alu_src_imm,
        mem_read,
        mem_write,
        branch,
        jump,
        jump_reg,
        is_lui,
        is_auipc
    };

    // Instruction encoding helpers

    function [31:0] enc_r;
        input [6:0] f7;
        input [4:0] r2;
        input [4:0] r1;
        input [2:0] f3;
        input [4:0] dest;
        input [6:0] op;
        begin
            enc_r = {f7, r2, r1, f3, dest, op};
        end
    endfunction

    function [31:0] enc_i;
        input [11:0] imm;
        input [4:0] r1;
        input [2:0] f3;
        input [4:0] dest;
        input [6:0] op;
        begin
            enc_i = {imm, r1, f3, dest, op};
        end
    endfunction

    // Self-checking verification task

    task check;
        input [8*40-1:0] name;
        input [31:0] inst;
        input [3:0] expected_alu;
        input [2:0] expected_imm;
        input [2:0] expected_ai;
        input [8:0] expected_ctrl;
        input expected_illegal;

        begin

            instruction = inst;
            #5;

            checks = checks + 1;

            if (
                (alu_op !== expected_alu) ||
                (imm_type !== expected_imm) ||
                (ai_op !== expected_ai) ||
                (controls !== expected_ctrl) ||
                (illegal_instruction !== expected_illegal) ||
                (opcode !== inst[6:0]) ||
                (funct3 !== inst[14:12]) ||
                (funct7 !== inst[31:25]) ||
                (rs1 !== inst[18:15]) ||
                (rs2 !== inst[23:20]) ||
                (rd !== inst[10:7])
            ) begin

                errors = errors + 1;

                $display("FAIL: %0s", name);
                $display("Instruction: %h", inst);

                $display(
                    "ALU=%h IMM=%h AI=%h CTRL=%h ILLEGAL=%b",
                    alu_op, imm_type, ai_op,
                    controls, illegal_instruction
                );

                $display(
                    "Expected: %h %h %h %h %b",
                    expected_alu, expected_imm,
                    expected_ai, expected_ctrl,
                    expected_illegal
                );

            end else begin

                $display("PASS: %0s", name);

            end

        end
    endtask

    task check_illegal;
        input [8*40-1:0] name;
        input [31:0] inst;
        begin
            check(name, inst, 4'd0, 3'd0, 3'd0,
                  CTRL_NONE, 1'b1);
        end
    endtask

    initial begin

        $dumpfile("instruction_decoder.vcd");
        $dumpvars(0, tb_instruction_decoder);

        instruction = 32'd0;

        $display("====================================");
        $display("UTEQ RV32E DECODER VERIFICATION");
        $display("====================================");

        // 1. Register-register instructions
        // 10 checks

        check("ADD",  enc_r(0,2,1,0,3,7'h33),
              0,0,0,CTRL_WRITE,0);

        check("SUB",  enc_r(32,2,1,0,3,7'h33),
              1,0,0,CTRL_WRITE,0);

        check("AND",  enc_r(0,2,1,7,3,7'h33),
              2,0,0,CTRL_WRITE,0);

        check("OR",   enc_r(0,2,1,6,3,7'h33),
              3,0,0,CTRL_WRITE,0);

        check("XOR",  enc_r(0,2,1,4,3,7'h33),
              4,0,0,CTRL_WRITE,0);

        check("SLL",  enc_r(0,2,1,1,3,7'h33),
              5,0,0,CTRL_WRITE,0);

        check("SRL",  enc_r(0,2,1,5,3,7'h33),
              6,0,0,CTRL_WRITE,0);

        check("SRA",  enc_r(32,2,1,5,3,7'h33),
              7,0,0,CTRL_WRITE,0);

        check("SLT",  enc_r(0,2,1,2,3,7'h33),
              8,0,0,CTRL_WRITE,0);

        check("SLTU", enc_r(0,2,1,3,3,7'h33),
              9,0,0,CTRL_WRITE,0);

        // 2. Register-immediate instructions
        // 9 checks

        check("ADDI", enc_i(12'hFFF,1,0,3,7'h13),
              0,1,0,CTRL_WRITE|CTRL_IMM,0);

        check("ANDI", enc_i(12'hABC,1,7,3,7'h13),
              2,1,0,CTRL_WRITE|CTRL_IMM,0);

        check("ORI", enc_i(12'h800,1,6,3,7'h13),
              3,1,0,CTRL_WRITE|CTRL_IMM,0);

        check("XORI", enc_i(12'h555,1,4,3,7'h13),
              4,1,0,CTRL_WRITE|CTRL_IMM,0);

        check("SLLI", enc_i(12'h01F,1,1,3,7'h13),
              5,1,0,CTRL_WRITE|CTRL_IMM,0);

        check("SRLI", enc_i(12'h01F,1,5,3,7'h13),
              6,1,0,CTRL_WRITE|CTRL_IMM,0);

        check("SRAI", enc_i(12'h41F,1,5,3,7'h13),
              7,1,0,CTRL_WRITE|CTRL_IMM,0);

        check("SLTI", enc_i(12'hFFF,1,2,3,7'h13),
              8,1,0,CTRL_WRITE|CTRL_IMM,0);

        check("SLTIU", enc_i(12'hFFF,1,3,3,7'h13),
              9,1,0,CTRL_WRITE|CTRL_IMM,0);

        // 3. Memory loads
        // 5 checks

        check("LB", enc_i(4,1,0,3,7'h03),
              0,1,0,CTRL_WRITE|CTRL_IMM|CTRL_LOAD,0);

        check("LH", enc_i(4,1,1,3,7'h03),
              0,1,0,CTRL_WRITE|CTRL_IMM|CTRL_LOAD,0);

        check("LW", enc_i(4,1,2,3,7'h03),
              0,1,0,CTRL_WRITE|CTRL_IMM|CTRL_LOAD,0);

        check("LBU", enc_i(4,1,4,3,7'h03),
              0,1,0,CTRL_WRITE|CTRL_IMM|CTRL_LOAD,0);

        check("LHU", enc_i(4,1,5,3,7'h03),
              0,1,0,CTRL_WRITE|CTRL_IMM|CTRL_LOAD,0);

        // 4. Memory stores
        // 3 checks

        check("SB", enc_r(0,2,1,0,16,7'h23),
              0,2,0,CTRL_IMM|CTRL_STORE,0);

        check("SH", enc_r(0,2,1,1,16,7'h23),
              0,2,0,CTRL_IMM|CTRL_STORE,0);

        check("SW", enc_r(0,2,1,2,16,7'h23),
              0,2,0,CTRL_IMM|CTRL_STORE,0);

        // 5. Conditional branches
        // 6 checks

        check("BEQ", enc_r(0,2,1,0,16,7'h63),
              1,3,0,CTRL_BR,0);

        check("BNE", enc_r(0,2,1,1,16,7'h63),
              1,3,0,CTRL_BR,0);

        check("BLT", enc_r(0,2,1,4,16,7'h63),
              8,3,0,CTRL_BR,0);

        check("BGE", enc_r(0,2,1,5,16,7'h63),
              8,3,0,CTRL_BR,0);

        check("BLTU", enc_r(0,2,1,6,16,7'h63),
              9,3,0,CTRL_BR,0);

        check("BGEU", enc_r(0,2,1,7,16,7'h63),
              9,3,0,CTRL_BR,0);

        // 6. Jumps and upper immediates
        // 4 checks

        check("JAL", 32'h800000EF,
              0,5,0,CTRL_WRITE|CTRL_JUMP,0);

        check("JALR", enc_i(4,1,0,3,7'h67),
              0,1,0,CTRL_WRITE|CTRL_IMM|
              CTRL_JUMP|CTRL_JREG,0);

        check("LUI", 32'hABCDE1B7,
              0,4,0,CTRL_WRITE|CTRL_IMM|CTRL_LUI,0);

        check("AUIPC", 32'hABCDE197,
              0,4,0,CTRL_WRITE|CTRL_IMM|CTRL_AUIPC,0);

        // 7. Custom AI instructions
        // 4 checks

        check("MAC", enc_r(0,2,1,0,0,7'h0B),
              0,0,1,CTRL_NONE,0);

        check("MACCLR", enc_r(0,0,0,1,0,7'h0B),
              0,0,2,CTRL_NONE,0);

        check("MACRD", enc_r(0,0,0,2,3,7'h0B),
              0,0,3,CTRL_WRITE,0);

        check("RELU", enc_r(0,0,1,3,3,7'h0B),
              0,0,4,CTRL_WRITE,0);

        // 8. Illegal or unsupported instructions
        // 20 checks

        check_illegal("Unknown opcode", 32'hFFFFFFFF);

        check_illegal("Zero instruction", 32'h00000000);

        check_illegal("Invalid rs1 x16",
            enc_r(0,2,16,0,3,7'h33));

        check_illegal("Invalid rs2 x16",
            enc_r(0,16,1,0,3,7'h33));

        check_illegal("Invalid rd x16",
            enc_r(0,2,1,0,16,7'h33));

        check_illegal("Unsupported MUL",
            enc_r(1,2,1,0,3,7'h33));

        check_illegal("Invalid AND funct7",
            enc_r(32,2,1,7,3,7'h33));

        check_illegal("Invalid SLLI encoding",
            enc_i(12'h020,1,1,3,7'h13));

        check_illegal("Invalid SRLI encoding",
            enc_i(12'h020,1,5,3,7'h13));

        check_illegal("Invalid load funct3",
            enc_i(0,1,3,3,7'h03));

        check_illegal("Invalid store funct3",
            enc_r(0,2,1,3,0,7'h23));

        check_illegal("Invalid branch funct3",
            enc_r(0,2,1,2,0,7'h63));

        check_illegal("Invalid JALR funct3",
            enc_i(0,1,1,3,7'h67));

        check_illegal("Invalid MAC destination",
            enc_r(0,2,1,0,3,7'h0B));

        check_illegal("Invalid MAC source",
            enc_r(0,16,1,0,0,7'h0B));

        check_illegal("Invalid MACCLR operands",
            enc_r(0,1,0,1,0,7'h0B));

        check_illegal("Invalid MACRD operands",
            enc_r(0,0,1,2,3,7'h0B));

        check_illegal("Invalid RELU rs2",
            enc_r(0,2,1,3,3,7'h0B));

        check_illegal("Invalid custom funct7",
            enc_r(1,2,1,0,0,7'h0B));

        check_illegal("Invalid custom funct3",
            enc_r(0,0,0,7,0,7'h0B));

        // Final verification summary

        $display("====================================");
        $display("Total checks: %0d", checks);
        $display("Total errors: %0d", errors);

        if ((errors == 0) && (checks == 61)) begin

            $display("ALL 61 DECODER CHECKS PASSED");

        end else begin

            $fatal(1, "DECODER VERIFICATION FAILED");

        end

        $display("====================================");

        $finish;

    end

endmodule

`default_nettype wire
