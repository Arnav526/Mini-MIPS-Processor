// processor.v
// CS220 Lab#9 - Three-Cycle MIPS Processor
// Supports: all previous instructions + lui + lw/lh/lb/lhu/lbu/sw/sh/sb + keyboard input

`include "defs.vh"

module Processor (
    input         clk,
    input         reset,

    // Instruction memory interface
    output reg [7:0]  ins_addr,
    input      [31:0] ins,
    output reg        ins_valid,   // 1 when fetching instruction

    // Data memory interface
    output reg [7:0]  data_addr,
    output reg        data_addr_valid,
    output reg [1:0]  data_mem_command,
    output reg [31:0] store_value,
    input      [31:0] load_value,

    // Environment outputs
    output reg        done,
    output reg [31:0] result,
    output reg        flush_io_regs,
    output reg [31:0] io_reg0, io_reg1, io_reg2, io_reg3,
    output reg [31:0] total_cycles,
    output reg [31:0] proc_cycles,
    output reg [31:0] print_count,

    // Keyboard input
    output reg        waiting_for_input,
    input      [31:0] input_value,
    input             input_value_valid,

    // Store-done handshake (from environment)
    input             done_storing,
    input             done_copying_io_regs
);

    // -------------------------------------------------------
    // Register file
    // -------------------------------------------------------
    reg [31:0] regfile [0:31];

    // -------------------------------------------------------
    // PC
    // -------------------------------------------------------
    reg [7:0] pc;       // word address of current instruction

    // -------------------------------------------------------
    // Pipeline state: 3 cycles per instruction
    // cycle_count: 0 = fetch, 1 = execute, 2 = writeback
    // -------------------------------------------------------
    reg [1:0] cycle;

    // -------------------------------------------------------
    // Instruction fields (registered after fetch)
    // -------------------------------------------------------
    reg [31:0] cur_ins;
    wire [5:0]  opcode = cur_ins[31:26];
    wire [4:0]  rs     = cur_ins[25:21];
    wire [4:0]  rt     = cur_ins[20:16];
    wire [4:0]  rd     = cur_ins[15:11];
    wire [4:0]  shamt  = cur_ins[10:6];
    wire [5:0]  funct  = cur_ins[5:0];
    wire [15:0] imm16  = cur_ins[15:0];
    wire [25:0] jimm   = cur_ins[25:0];

    // Sign-extended immediate
    wire [31:0] sign_ext_imm = {{16{imm16[15]}}, imm16};
    // Zero-extended immediate (for lui upper bits)
    wire [31:0] zero_ext_imm = {16'b0, imm16};

    // Branch target = PC+1 + sign_ext_imm  (word addresses)
    wire [31:0] branch_offset_word = sign_ext_imm;

    // -------------------------------------------------------
    // ALU wires
    // -------------------------------------------------------
    wire [31:0] alu_dest;
    wire        alu_dest_valid;
    wire        alu_branch_taken;
    wire [31:0] alu_branch_target;

    ALU alu_inst (
        .opcode        (opcode),
        .funct         (funct),
        .A             (regfile[rs]),
        .B             (regfile[rt]),
        .shamt         (shamt),
        .branch_offset (sign_ext_imm),
        .dest          (alu_dest),
        .dest_valid    (alu_dest_valid),
        .branch_taken  (alu_branch_taken),
        .branch_target (alu_branch_target)
    );

    // -------------------------------------------------------
    // Internal registers latched from ALU in execute cycle
    // -------------------------------------------------------
    reg [31:0] latch_alu_dest;
    reg        latch_alu_dest_valid;
    reg        latch_branch_taken;
    reg [31:0] latch_branch_target;
    reg [4:0]  latch_dest_reg;   // which register to write
    reg [31:0] latch_load_val;   // value to write for loads
    reg        latch_is_load;

    // -------------------------------------------------------
    // Cycle / total counters
    // -------------------------------------------------------
    reg [31:0] cycle_cnt;
    reg [31:0] proc_cnt;

    // -------------------------------------------------------
    // Stall flag
    // -------------------------------------------------------
    reg stall;

    // -------------------------------------------------------
    // Helpers to detect instruction class
    // -------------------------------------------------------
    function is_load;
        input [5:0] op;
        is_load = (op == `OP_LB || op == `OP_LH || op == `OP_LW ||
                   op == `OP_LBU || op == `OP_LHU);
    endfunction

    function is_store;
        input [5:0] op;
        is_store = (op == `OP_SB || op == `OP_SH || op == `OP_SW);
    endfunction

    // -------------------------------------------------------
    // Compute word to write to register for load instructions
    // byte_addr is the full 32-bit byte address from ALU
    // -------------------------------------------------------
    function [31:0] compute_load_word;
        input [5:0]  op;
        input [1:0]  byte_offset; // byte_addr[1:0]
        input [31:0] lval;        // 32-bit word from memory (big-endian)
        reg [7:0] b;
        reg [15:0] h;
        begin
            case (op)
                `OP_LW:  compute_load_word = lval;
                `OP_LB: begin
                    // big-endian: byte 0 is bits [31:24]
                    case (byte_offset)
                        2'd0: b = lval[31:24];
                        2'd1: b = lval[23:16];
                        2'd2: b = lval[15:8];
                        2'd3: b = lval[7:0];
                        default: b = 8'd0;
                    endcase
                    compute_load_word = {{24{b[7]}}, b};
                end
                `OP_LBU: begin
                    case (byte_offset)
                        2'd0: b = lval[31:24];
                        2'd1: b = lval[23:16];
                        2'd2: b = lval[15:8];
                        2'd3: b = lval[7:0];
                        default: b = 8'd0;
                    endcase
                    compute_load_word = {24'b0, b};
                end
                `OP_LH: begin
                    case (byte_offset[1])
                        1'b0: h = lval[31:16];
                        1'b1: h = lval[15:0];
                        default: h = 16'd0;
                    endcase
                    compute_load_word = {{16{h[15]}}, h};
                end
                `OP_LHU: begin
                    case (byte_offset[1])
                        1'b0: h = lval[31:16];
                        1'b1: h = lval[15:0];
                        default: h = 16'd0;
                    endcase
                    compute_load_word = {16'b0, h};
                end
                default: compute_load_word = lval;
            endcase
        end
    endfunction

    // -------------------------------------------------------
    // Compute store_value for sb/sh (read-modify-write)
    // -------------------------------------------------------
    function [31:0] compute_store_word;
        input [5:0]  op;
        input [1:0]  byte_offset;
        input [31:0] lval;   // existing word in memory
        input [31:0] rval;   // regfile[rt]
        begin
            case (op)
                `OP_SW: compute_store_word = rval;
                `OP_SB: begin
                    case (byte_offset)
                        2'd0: compute_store_word = {rval[7:0], lval[23:0]};
                        2'd1: compute_store_word = {lval[31:24], rval[7:0], lval[15:0]};
                        2'd2: compute_store_word = {lval[31:16], rval[7:0], lval[7:0]};
                        2'd3: compute_store_word = {lval[31:8], rval[7:0]};
                        default: compute_store_word = lval;
                    endcase
                end
                `OP_SH: begin
                    case (byte_offset[1])
                        1'b0: compute_store_word = {rval[15:0], lval[15:0]};
                        1'b1: compute_store_word = {lval[31:16], rval[15:0]};
                        default: compute_store_word = lval;
                    endcase
                end
                default: compute_store_word = rval;
            endcase
        end
    endfunction

    // -------------------------------------------------------
    // Main sequential logic
    // -------------------------------------------------------
    integer k;

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            pc                <= 8'd0;
            cycle             <= 2'd0;
            cur_ins           <= 32'd0;
            done              <= 1'b0;
            flush_io_regs     <= 1'b0;
            ins_valid         <= 1'b0;
            data_addr_valid   <= 1'b0;
            data_mem_command  <= `READ_COMMAND;
            store_value       <= 32'd0;
            data_addr         <= 8'd0;
            waiting_for_input <= 1'b0;
            stall             <= 1'b0;
            result            <= 32'd0;
            total_cycles      <= 32'd0;
            proc_cycles       <= 32'd0;
            print_count       <= 32'd0;
            latch_is_load     <= 1'b0;
            for (k = 0; k < 32; k = k + 1)
                regfile[k] <= 32'd0;
            io_reg0 <= 32'd0;
            io_reg1 <= 32'd0;
            io_reg2 <= 32'd0;
            io_reg3 <= 32'd0;
            cycle_cnt <= 32'd0;
            proc_cnt  <= 32'd0;
        end else begin
            total_cycles <= total_cycles + 32'd1;

            // ------------------------------------------------
            // STALL: waiting for keyboard input
            // ------------------------------------------------
            if (waiting_for_input) begin
                if (input_value_valid) begin
                    waiting_for_input <= 1'b0;
                    // stall until input_value_valid goes low
                end
                // stay stalled; writeback will happen once valid deasserts
            end else if (stall) begin
                // stall was waiting for input_value_valid to deassert
                // now write input_value to destination register
                regfile[latch_dest_reg] <= input_value;
                stall  <= 1'b0;
                pc     <= pc + 8'd1;
                cycle  <= 2'd0;
                ins_valid <= 1'b0;
                data_addr_valid <= 1'b0;
            end else begin
                // ------------------------------------------------
                // Normal three-cycle pipeline
                // ------------------------------------------------
                case (cycle)
                    // ---- CYCLE 0: Fetch ----
                    2'd0: begin
                        if (!done_storing) begin
                            // Wait for environment to finish loading program
                        end else begin
                            ins_valid       <= 1'b1;
                            ins_addr        <= pc;
                            data_addr_valid <= 1'b0;
                            proc_cnt        <= proc_cnt + 32'd1;
                            cycle           <= 2'd1;
                        end
                    end

                    // ---- CYCLE 1: Execute ----
                    2'd1: begin
                        ins_valid <= 1'b0;
                        cur_ins   <= ins;

                        // Latch ALU results (computed combinationally)
                        latch_alu_dest       <= alu_dest;
                        latch_alu_dest_valid <= alu_dest_valid;
                        latch_branch_taken   <= alu_branch_taken;
                        latch_branch_target  <= alu_branch_target;
                        latch_is_load        <= 1'b0;

                        // Determine destination register
                        if (ins[31:26] == `OP_RTYPE) begin
                            latch_dest_reg <= ins[15:11]; // rd
                        end else begin
                            latch_dest_reg <= ins[20:16]; // rt
                        end

                        // Handle syscall in execute stage
                        if (ins[31:26] == `OP_SYSCALL) begin
                            if (regfile[ins[25:21]] == `SYS_read) begin
                                // Keyboard input
                                waiting_for_input <= 1'b1;
                                latch_dest_reg    <= ins[15:11]; // rd
                                stall             <= 1'b1;
                                cycle             <= 2'd0; // don't advance
                            end else if (regfile[ins[25:21]] == `SYS_write) begin
                                // Print
                                result <= regfile[ins[15:11]];
                                // io_regs: shift-in style (up to 4)
                                io_reg0 <= io_reg1;
                                io_reg1 <= io_reg2;
                                io_reg2 <= io_reg3;
                                io_reg3 <= regfile[ins[15:11]];
                                print_count <= print_count + 32'd1;
                                flush_io_regs <= 1'b1;
                                cycle <= 2'd0;
                                pc    <= pc + 8'd1;
                            end else if (regfile[ins[25:21]] == `SYS_exit) begin
                                done  <= 1'b1;
                                cycle <= 2'd0;
                            end else begin
                                cycle <= 2'd2;
                            end
                        end
                        // Load/store: issue memory command
                        else if (is_load(ins[31:26])) begin
                            data_addr       <= alu_dest[9:2]; // word address
                            data_addr_valid <= 1'b1;
                            data_mem_command<= `READ_COMMAND;
                            latch_is_load   <= 1'b1;
                            // dest register = rt
                            latch_dest_reg  <= ins[20:16];
                            cycle <= 2'd2;
                        end else if (is_store(ins[31:26])) begin
                            data_addr       <= alu_dest[9:2];
                            data_addr_valid <= 1'b1;
                            if (ins[31:26] == `OP_SW)
                                data_mem_command <= `WRITE_COMMAND;
                            else
                                data_mem_command <= `SUBWORD_WRITE_COMMAND;
                            // store_value computed in WB once load_value is known
                            cycle <= 2'd2;
                        end else begin
                            cycle <= 2'd2;
                        end
                    end

                    // ---- CYCLE 2: Writeback ----
                    2'd2: begin
                        flush_io_regs   <= 1'b0;
                        data_addr_valid <= 1'b0;

                        // Load: compute and write value
                        if (is_load(opcode)) begin
                            regfile[latch_dest_reg] <=
                                compute_load_word(opcode, latch_alu_dest[1:0], load_value);
                        end
                        // Store: compute word to write
                        else if (is_store(opcode)) begin
                            store_value <= compute_store_word(opcode,
                                            latch_alu_dest[1:0], load_value, regfile[rt]);
                            // Memory module writes on next clock (write_enable is gated externally)
                        end
                        // LUI
                        else if (opcode == `OP_LUI) begin
                            regfile[latch_dest_reg] <= {imm16, 16'b0};
                        end
                        // JAL / JALR: write return address
                        else if (opcode == `OP_RTYPE && funct == `FUNC_JALR) begin
                            regfile[latch_dest_reg] <= {24'b0, pc + 8'd1};
                        end else if (opcode == `OP_JAL) begin
                            regfile[31] <= {24'b0, pc + 8'd1};
                        end
                        // Normal ALU writeback
                        else if (latch_alu_dest_valid) begin
                            if (latch_dest_reg != 5'd0)
                                regfile[latch_dest_reg] <= latch_alu_dest;
                        end

                        // Update PC
                        if (latch_branch_taken) begin
                            if (opcode == `OP_RTYPE && (funct == `FUNC_JR || funct == `FUNC_JALR))
                                pc <= latch_branch_target[9:2];
                            else if (opcode == `OP_J || opcode == `OP_JAL)
                                pc <= {pc[7:6], jimm[5:0]}; // simplified for small memory
                            else
                                pc <= pc + latch_branch_target[7:0];
                        end else begin
                            pc <= pc + 8'd1;
                        end

                        cycle <= 2'd0;
                    end

                    default: cycle <= 2'd0;
                endcase
            end

            cycle_cnt <= cycle_cnt + 32'd1;
            proc_cycles <= proc_cnt;
        end
    end

    // regfile[0] always 0
    always @(posedge clk) begin
        regfile[0] <= 32'd0;
    end

endmodule
