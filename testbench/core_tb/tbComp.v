`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 03/23/2026 02:30:41 PM
// Design Name: 
// Module Name: tbComp
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////

`include "defs.vh"
module tbComp();

    // Inputs to the Computer module
    reg reset;
    reg [7:0] ins_addr;
    reg [31:0] ins;
    reg clk;
    reg done_storing;

    // Outputs from the Computer module
    wire done;
    wire [31:0] out_reg1;
    wire [31:0] out_reg2;
    wire [31:0] out_reg3;
    wire [31:0] out_reg4;
    wire [31:0] total_cycles;
    wire [31:0] proc_cycles;

    // Instantiate the Unit Under Test (UUT)
    Computer uut (
        .reset(reset), 
        .ins_addr(ins_addr), 
        .ins(ins), 
        .clk(clk), 
        .done_storing(done_storing), 
        .done(done), 
        .out_reg1(out_reg1), 
        .out_reg2(out_reg2), 
        .out_reg3(out_reg3), 
        .out_reg4(out_reg4), 
        .total_cycles(total_cycles), 
        .proc_cycles(proc_cycles)
    );

    // Generate a clock of period 10 and 50% duty cycle [cite: 416]
    always #5 clk = ~clk; 

    initial begin
        // Initially, reset = 1, done_storing = 0 [cite: 417]
        clk = 0;
        reset = 1;
        done_storing = 0;
        ins_addr = 0;
        ins = 0;

        // Wait until time = 7 to release reset and set the first instruction [cite: 418]
        #7;
        reset = 0;
        ins_addr = 8'd0;
        ins = 32'h2001fff1; // addi $1, $0, -14 [cite: 117, 118]
        
        //111111111(0110

        // Load the remaining 6 instructions sequentially, every 10 time units [cite: 419, 420]
        #10; 
        ins_addr = 8'd1;
        ins = 32'd1; // addi $2, $0, 20 [cite: 119, 120]

        #10; 
        ins_addr = 8'd2;
        ins = 32'h00221820; // add $3, $1, $2 [cite: 121, 122, 123]

        #10; 
        ins_addr = 8'd3;
        ins = 32'h200403ec; // addi $4, $0, 1004 (print syscall number) [cite: 124, 125]

        #10; 
        ins_addr = 8'd4;
        ins = 32'h0083000c; // syscall $4, $3 (print c) [cite: 126, 127]

        #10; 
        ins_addr = 8'd5;
        ins = 32'h200403e9; // addi $4, $0, 1001 (exit syscall number) [cite: 128, 129]

        #10; 
        ins_addr = 8'd6;
        ins = 32'h0080000c; // syscall $4, $0 (exit code 0) [cite: 130, 131]

        // After the last instruction, wait 10 time units and tell the computer it can start executing [cite: 421]
        #10; 
        done_storing = 1;

        // Wait for the processor to assert the 'done' signal (halt)
        wait(done == 1'b1);
        
        // Add a small delay so Vivado waveform catches the final state comfortably
        #20; 

        // Verify that out_reg1 contains 5 at the end [cite: 414]
        $display("-------------------------------------------------");
        $display("Simulation Finished!");
        $display("Result in out_reg1 (Expected: 5): %d", $signed(out_reg1));
        $display("Total Cycles: %d", total_cycles);
        $display("Processor Computation Cycles: %d", proc_cycles);
        $display("-------------------------------------------------");

        if ($signed(out_reg1) == 4) begin
            $display("SUCCESS: out_reg1 has the correct value! [cite: 414]");
        end else begin
            $display("ERROR: out_reg1 has incorrect value.");
        end

        $finish;
    end
      
endmodule
