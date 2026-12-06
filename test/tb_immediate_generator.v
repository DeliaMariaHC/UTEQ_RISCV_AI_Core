/*
 * Project: UTEQ-RISC-V AI Core
 * Testbench: RV32E Immediate Generator
 * Authors: Delia Hurtado and Ruben Velazquez
 * Universidad Tecnologica de Queretaro (UTEQ)
 * Mexico, 2026
 *
 * SPDX-License-Identifier: Apache-2.0
 */

`timescale 1ns/1ps
`default_nettype none

module tb_immediate_generator;

    reg  [31:0] instruction;
    reg  [2:0]  imm_type;
    wire [31:0] immediate;

    integer checks;
    integer errors;
    
    
    localparam IMM_NONE = 3'b000;
    localparam IMM_I    = 3'b001;
    localparam IMM_S    = 3'b010;
    localparam IMM_B    = 3'b011;
    localparam IMM_U    = 3'b100;
    localparam IMM_J    = 3'b101;

    immediate_generator dut (
        .instruction(instruction),
        .imm_type(imm_type),
        .immediate(immediate)
    );

    // Self-checking verification task

    task check;
        input [2:0]  format;
        input [31:0] instr;
        input [31:0] expected;

        begin

            imm_type    = format;
            instruction = instr;

            #10;

            checks = checks + 1;

            if (immediate !== expected) begin

                errors = errors + 1;

                $display(
                    "FAIL: format=%b instr=%h expected=%h got=%h",
                    format,
                    instr,
                    expected,
                    immediate
                );

            end else begin

                $display(
                    "PASS: format=%b instr=%h immediate=%h",
                    format,
                    instr,
                    immediate
                );

            end

        end
    endtask

    initial begin

        $dumpfile("immediate_generator.vcd");
        $dumpvars(0, tb_immediate_generator);

        checks      = 0;
        errors      = 0;
        instruction = 32'b0;
        imm_type    = 3'b0;

        $display("========================================");
        $display("UTEQ-RISC-V AI Core");
        $display("Immediate Generator Verification");
        $display("========================================");

        // ====================================
        // I-TYPE: 6 checks
        // ====================================

        check(IMM_I, 32'h00000013, 32'h00000000);
        check(IMM_I, 32'h00100013, 32'h00000001);
        check(IMM_I, 32'h02A00013, 32'h0000002A);
        check(IMM_I, 32'h7FF00013, 32'h000007FF);
        check(IMM_I, 32'h80000013, 32'hFFFFF800);
        check(IMM_I, 32'hFFF00013, 32'hFFFFFFFF);

        // ====================================
        // S-TYPE: 6 checks
        // ====================================

        check(IMM_S, 32'h00002023, 32'h00000000);
        check(IMM_S, 32'h000020A3, 32'h00000001);
        check(IMM_S, 32'h02002523, 32'h0000002A);
        check(IMM_S, 32'h7E002FA3, 32'h000007FF);
        check(IMM_S, 32'h80002023, 32'hFFFFF800);
        check(IMM_S, 32'hFE002FA3, 32'hFFFFFFFF);

        // ====================================
        // B-TYPE: 6 checks
        // ====================================

        check(IMM_B, 32'h00000063, 32'h00000000);
        check(IMM_B, 32'h00000163, 32'h00000002);
        check(IMM_B, 32'h00000463, 32'h00000008);
        check(IMM_B, 32'h7E000FE3, 32'h00000FFE);
        check(IMM_B, 32'h80000063, 32'hFFFFF000);
        check(IMM_B, 32'hFE000FE3, 32'hFFFFFFFE);

        // ====================================
        // U-TYPE: 5 checks
        // ====================================

        check(IMM_U, 32'h00000037, 32'h00000000);
        check(IMM_U, 32'h00001037, 32'h00001000);
        check(IMM_U, 32'h12345037, 32'h12345000);
        check(IMM_U, 32'h80000037, 32'h80000000);
        check(IMM_U, 32'hFFFFF037, 32'hFFFFF000);

        // ====================================
        // J-TYPE: 6 checks
        // ====================================

        check(IMM_J, 32'h0000006F, 32'h00000000);
        check(IMM_J, 32'h0020006F, 32'h00000002);
        check(IMM_J, 32'h0100006F, 32'h00000010);
        check(IMM_J, 32'h7FFFF06F, 32'h000FFFFE);
        check(IMM_J, 32'h8000006F, 32'hFFF00000);
        check(IMM_J, 32'hFFFFF06F, 32'hFFFFFFFE);

        // ====================================
        // NONE AND INVALID SELECTORS: 3 checks
        // ====================================
        
        check(IMM_NONE, 32'hFFFFFFFF, 32'h00000000);
        check(3'b110, 32'hFFFFFFFF, 32'h00000000);
        check(3'b111, 32'hFFFFFFFF, 32'h00000000);


        // ====================================
        // FINAL RESULTS
        // ====================================

        $display("========================================");
        $display("Total checks: %0d", checks);
        $display("Total errors: %0d", errors);

        if ((errors == 0) && (checks == 32)) begin

            $display("ALL 32 IMMEDIATE CHECKS PASSED");
            $display("========================================");
            $finish;

        end else begin

            $fatal(1, "IMMEDIATE GENERATOR VERIFICATION FAILED");

        end

    end

endmodule

`default_nettype wire
