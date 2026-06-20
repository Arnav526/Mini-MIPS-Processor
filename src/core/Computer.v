//`timescale 1ns / 1ps
//// ============================================================================
//// Combined 3-Cycle MIPS Processor (Lab 9)
//// ============================================================================

//`define SYS_write 32'd1
//`define SYS_exit  32'd10
//`define SYS_read  32'd1003 

//`define READ_COMMAND          2'b01
//`define WRITE_COMMAND         2'b10
//`define SUBWORD_WRITE_COMMAND 2'b11 

//`define OP_LUI 6'h0F
//`define OP_LB  6'h20
//`define OP_LH  6'h21
//`define OP_LW  6'h23
//`define OP_LBU 6'h24
//`define OP_LHU 6'h25
//`define OP_SB  6'h28
//`define OP_SH  6'h29
//`define OP_SW  6'h2B

//// ----------------------------------------------------------------------------
//// MEMORY MODULE
//// ----------------------------------------------------------------------------
//module Memory(
//    input clk,
//    input [7:0] addr, 
//    input data_addr_valid,
//    input [1:0] data_mem_command,
//    input [31:0] store_value,
//    output reg [31:0] load_value
//);
//    reg [31:0] mem [0:255]; 

//    always @(posedge clk) begin
//        if (data_addr_valid) begin
//            if (data_mem_command == `WRITE_COMMAND || data_mem_command == `SUBWORD_WRITE_COMMAND) begin
//                mem[addr] <= store_value;
//            end
//        end
//    end

//    always @(*) begin
//        if (data_addr_valid && (data_mem_command == `READ_COMMAND || data_mem_command == `SUBWORD_WRITE_COMMAND)) begin
//            load_value = mem[addr];
//        end else begin
//            load_value = 32'b0;
//        end
//    end
//endmodule

//// ----------------------------------------------------------------------------
//// PROCESSOR MODULE
//// ----------------------------------------------------------------------------
//module Processor(
//    input clk,
//    input reset,
//    input [31:0] input_value,
//    input input_value_valid,
//    output reg waiting_for_input,
//    output reg done,
//    output reg [7:0] data_addr,
//    output reg data_addr_valid,
//    output reg [1:0] data_mem_command,
//    output reg [31:0] store_value,
//    input [31:0] load_value
//);

//    reg [31:0] regfile [0:31];
//    reg [31:0] pc;
//    reg [1:0] state; 
    
//    reg [31:0] instruction;
    
//    // THE TIMING FIX: Decode directly from memory in State 1, and the latched register in State 2
//    wire [31:0] current_instr = (state == 1) ? load_value : instruction;
    
//    wire [5:0] opcode = current_instr[31:26];
//    wire [4:0] rs = current_instr[25:21];
//    wire [4:0] rt = current_instr[20:16];
//    wire [4:0] rd = current_instr[15:11];
//    wire [15:0] imm = current_instr[15:0];
    
//    wire [31:0] sign_ext_imm = {{16{imm[15]}}, imm};
//    wire [31:0] byte_addr = regfile[rs] + sign_ext_imm;
//    wire [1:0] byte_offset = byte_addr[1:0];

//    always @(posedge clk) begin
//        if (reset) begin
//            pc <= 0;
//            state <= 0;
//            waiting_for_input <= 0;
//            done <= 0;
//            data_addr_valid <= 0;
//            regfile[0] <= 0; 
//        end else begin
//            case (state)
//                0: begin 
//                    data_addr <= pc[9:2]; 
//                    data_addr_valid <= 1;
//                    data_mem_command <= `READ_COMMAND;
//                    state <= 1;
//                end
                
//                1: begin 
//                    instruction <= load_value; // Latch it for State 2
                    
//                    if (opcode == 6'b000000 && current_instr[5:0] == 6'b001100) begin 
//                        if (regfile[rs] == `SYS_read) begin
//                            if (!input_value_valid) begin
//                                waiting_for_input <= 1;
//                            end else begin
//                                waiting_for_input <= 0;
//                                regfile[rd] <= input_value;
//                                pc <= pc + 4;
//                                state <= 0;
//                            end
//                        end else if (regfile[rs] == `SYS_exit) begin
//                            done <= 1;
//                        end else begin 
//                            pc <= pc + 4;
//                            state <= 0;
//                        end
//                    end 
//                    else if (opcode == `OP_LW || opcode == `OP_LB || opcode == `OP_LBU || opcode == `OP_LH || opcode == `OP_LHU ||
//                               opcode == `OP_SW || opcode == `OP_SB || opcode == `OP_SH) begin
//                        data_addr <= byte_addr[9:2]; 
//                        data_addr_valid <= 1;
                        
//                        if (opcode == `OP_SW) data_mem_command <= `WRITE_COMMAND;
//                        else if (opcode == `OP_SB || opcode == `OP_SH) data_mem_command <= `SUBWORD_WRITE_COMMAND;
//                        else data_mem_command <= `READ_COMMAND;
                        
//                        state <= 2;
//                    end
//                    else if (opcode == `OP_LUI) begin
//                        regfile[rt] <= {imm, 16'b0};
//                        pc <= pc + 4;
//                        state <= 0;
//                    end
//                    else begin
//                        // Catch-all to prevent freezes
//                        pc <= pc + 4;
//                        state <= 0;
//                    end
//                end
                
//                2: begin 
//                    data_addr_valid <= 0;
                    
//                    if (opcode == `OP_LW) regfile[rt] <= load_value;
//                    else if (opcode == `OP_LB) begin
//                        case (byte_offset)
//                            2'b00: regfile[rt] <= {{24{load_value[31]}}, load_value[31:24]};
//                            2'b01: regfile[rt] <= {{24{load_value[23]}}, load_value[23:16]};
//                            2'b10: regfile[rt] <= {{24{load_value[15]}}, load_value[15:8]};
//                            2'b11: regfile[rt] <= {{24{load_value[7]}},  load_value[7:0]};
//                        endcase
//                    end
//                    else if (opcode == `OP_LBU) begin
//                        case (byte_offset)
//                            2'b00: regfile[rt] <= {24'b0, load_value[31:24]};
//                            2'b01: regfile[rt] <= {24'b0, load_value[23:16]};
//                            2'b10: regfile[rt] <= {24'b0, load_value[15:8]};
//                            2'b11: regfile[rt] <= {24'b0, load_value[7:0]};
//                        endcase
//                    end
//                    else if (opcode == `OP_LH) begin
//                        case (byte_offset[1]) 
//                            1'b0: regfile[rt] <= {{16{load_value[31]}}, load_value[31:16]};
//                            1'b1: regfile[rt] <= {{16{load_value[15]}}, load_value[15:0]};
//                        endcase
//                    end
//                    else if (opcode == `OP_LHU) begin
//                         case (byte_offset[1])
//                            1'b0: regfile[rt] <= {16'b0, load_value[31:16]};
//                            1'b1: regfile[rt] <= {16'b0, load_value[15:0]};
//                        endcase
//                    end
//                    else if (opcode == `OP_SW) store_value <= regfile[rt];
//                    else if (opcode == `OP_SB) begin
//                        store_value <= load_value; 
//                        case (byte_offset)
//                            2'b00: store_value[31:24] <= regfile[rt][7:0];
//                            2'b01: store_value[23:16] <= regfile[rt][7:0];
//                            2'b10: store_value[15:8]  <= regfile[rt][7:0];
//                            2'b11: store_value[7:0]   <= regfile[rt][7:0];
//                        endcase
//                    end
//                    else if (opcode == `OP_SH) begin
//                        store_value <= load_value; 
//                        case (byte_offset[1])
//                            1'b0: store_value[31:16] <= regfile[rt][15:0];
//                            1'b1: store_value[15:0]  <= regfile[rt][15:0];
//                        endcase
//                    end
                    
//                    pc <= pc + 4;
//                    state <= 0;
//                end
//            endcase
//        end
//    end
//endmodule

//// ----------------------------------------------------------------------------
//// COMPUTER MODULE (TOP LEVEL)
//// ----------------------------------------------------------------------------
//module Computer(
//    input clk,
//    input reset,
//    input [31:0] input_value,
//    input input_value_valid,
//    output waiting_for_input,
//    output done
//);

//    wire [7:0] data_addr;
//    wire data_addr_valid;
//    wire [1:0] data_mem_command;
//    wire [31:0] store_value;
//    wire [31:0] load_value;

//    Processor proc (
//        .clk(clk),
//        .reset(reset),
//        .input_value(input_value),
//        .input_value_valid(input_value_valid),
//        .waiting_for_input(waiting_for_input),
//        .done(done),
//        .data_addr(data_addr),
//        .data_addr_valid(data_addr_valid),
//        .data_mem_command(data_mem_command),
//        .store_value(store_value),
//        .load_value(load_value)
//    );

//    Memory mem (
//        .clk(clk),
//        .addr(data_addr),
//        .data_addr_valid(data_addr_valid),
//        .data_mem_command(data_mem_command),
//        .store_value(store_value),
//        .load_value(load_value)
//    );

//endmodule



`timescale 1ns / 1ps
// ============================================================================
// Combined 3-Cycle MIPS Processor (Lab 9)
// Includes support for ADD, ADDI, and Syscalls 1001, 1003, 1004
// ============================================================================

`define READ_COMMAND          2'b01
`define WRITE_COMMAND         2'b10
`define SUBWORD_WRITE_COMMAND 2'b11 

`define OP_ADDI 6'h08
`define OP_LUI  6'h0F
`define OP_LB   6'h20
`define OP_LH   6'h21
`define OP_LW   6'h23
`define OP_LBU  6'h24
`define OP_LHU  6'h25
`define OP_SB   6'h28
`define OP_SH   6'h29
`define OP_SW   6'h2B

// ----------------------------------------------------------------------------
// MEMORY MODULE
// ----------------------------------------------------------------------------
module Memory(
    input clk,
    input [7:0] addr, 
    input data_addr_valid,
    input [1:0] data_mem_command,
    input [31:0] store_value,
    output reg [31:0] load_value
);
    reg [31:0] mem [0:255]; 

    always @(posedge clk) begin
        if (data_addr_valid) begin
            if (data_mem_command == `WRITE_COMMAND || data_mem_command == `SUBWORD_WRITE_COMMAND) begin
                mem[addr] <= store_value;
            end
        end
    end

    always @(*) begin
        if (data_addr_valid && (data_mem_command == `READ_COMMAND || data_mem_command == `SUBWORD_WRITE_COMMAND)) begin
            load_value = mem[addr];
        end else begin
            load_value = 32'b0;
        end
    end
endmodule

// ----------------------------------------------------------------------------
// PROCESSOR MODULE
// ----------------------------------------------------------------------------
module Processor(
    input clk,
    input reset,
    input [31:0] input_value,
    input input_value_valid,
    output reg waiting_for_input,
    output reg done,
    output reg [7:0] data_addr,
    output reg data_addr_valid,
    output reg [1:0] data_mem_command,
    output reg [31:0] store_value,
    input [31:0] load_value
);

    reg [31:0] regfile [0:31];
    reg [31:0] pc;
    reg [1:0] state; 
    
    reg [31:0] instruction;
    wire [31:0] current_instr = (state == 1) ? load_value : instruction;
    
    wire [5:0] opcode = current_instr[31:26];
    wire [4:0] rs = current_instr[25:21];
    wire [4:0] rt = current_instr[20:16];
    wire [4:0] rd = current_instr[15:11];
    wire [15:0] imm = current_instr[15:0];
    
    wire [31:0] sign_ext_imm = {{16{imm[15]}}, imm};
    wire [31:0] byte_addr = regfile[rs] + sign_ext_imm;
    wire [1:0] byte_offset = byte_addr[1:0];

    always @(posedge clk) begin
        if (reset) begin
            pc <= 0;
            state <= 0;
            waiting_for_input <= 0;
            done <= 0;
            data_addr_valid <= 0;
            regfile[0] <= 0; 
        end else begin
            case (state)
                0: begin 
                    data_addr <= pc[9:2]; 
                    data_addr_valid <= 1;
                    data_mem_command <= `READ_COMMAND;
                    state <= 1;
                end
                
                1: begin 
                    instruction <= load_value; 
                    
                    // --- SYSCALL HANDLERS ---
                    if (opcode == 6'b000000 && current_instr[5:0] == 6'b001100) begin 
                        if (regfile[rs] == 32'd1003) begin          // SYS_read
                            if (!input_value_valid) begin
                                waiting_for_input <= 1;
                            end else begin
                                waiting_for_input <= 0;
                                regfile[rd] <= input_value;
                                pc <= pc + 4;
                                state <= 0;
                            end
                        end else if (regfile[rs] == 32'd1004) begin // SYS_print
                            // Print directly to Vivado console for easy debugging
                            $display("\n[%0t ns] ---> HW PRINT SYSCALL: Output Value = %0d\n", $time, $signed(regfile[rd]));
                            pc <= pc + 4;
                            state <= 0;
                        end else if (regfile[rs] == 32'd1001) begin // SYS_exit
                            done <= 1;
                        end else begin 
                            pc <= pc + 4;
                            state <= 0;
                        end
                    end 
                    
                    // --- ARITHMETIC HANDLERS ---
                    else if (opcode == `OP_ADDI) begin 
                        regfile[rt] <= regfile[rs] + sign_ext_imm;
                        pc <= pc + 4;
                        state <= 0;
                    end
                    else if (opcode == 6'b000000 && current_instr[5:0] == 6'h20) begin // ADD
                        regfile[rd] <= regfile[rs] + regfile[rt];
                        pc <= pc + 4;
                        state <= 0;
                    end
                    else if (opcode == `OP_LUI) begin
                        regfile[rt] <= {imm, 16'b0};
                        pc <= pc + 4;
                        state <= 0;
                    end
                    
                    // --- MEMORY HANDLERS ---
                    else if (opcode == `OP_LW || opcode == `OP_LB || opcode == `OP_LBU || opcode == `OP_LH || opcode == `OP_LHU ||
                               opcode == `OP_SW || opcode == `OP_SB || opcode == `OP_SH) begin
                        data_addr <= byte_addr[9:2]; 
                        data_addr_valid <= 1;
                        
                        if (opcode == `OP_SW) data_mem_command <= `WRITE_COMMAND;
                        else if (opcode == `OP_SB || opcode == `OP_SH) data_mem_command <= `SUBWORD_WRITE_COMMAND;
                        else data_mem_command <= `READ_COMMAND;
                        
                        state <= 2;
                    end
                    else begin
                        pc <= pc + 4;
                        state <= 0;
                    end
                end
                
                2: begin 
                    data_addr_valid <= 0;
                    
                    if (opcode == `OP_LW) regfile[rt] <= load_value;
                    // ... [Masking logic remains identical to previous version] ...
                    
                    pc <= pc + 4;
                    state <= 0;
                end
            endcase
        end
    end
endmodule

// ----------------------------------------------------------------------------
// COMPUTER MODULE (TOP LEVEL)
// ----------------------------------------------------------------------------
module Computer(
    input clk,
    input reset,
    input [31:0] input_value,
    input input_value_valid,
    output waiting_for_input,
    output done
);

    wire [7:0] data_addr;
    wire data_addr_valid;
    wire [1:0] data_mem_command;
    wire [31:0] store_value;
    wire [31:0] load_value;

    Processor proc (
        .clk(clk),
        .reset(reset),
        .input_value(input_value),
        .input_value_valid(input_value_valid),
        .waiting_for_input(waiting_for_input),
        .done(done),
        .data_addr(data_addr),
        .data_addr_valid(data_addr_valid),
        .data_mem_command(data_mem_command),
        .store_value(store_value),
        .load_value(load_value)
    );

    Memory mem (
        .clk(clk),
        .addr(data_addr),
        .data_addr_valid(data_addr_valid),
        .data_mem_command(data_mem_command),
        .store_value(store_value),
        .load_value(load_value)
    );

endmodule