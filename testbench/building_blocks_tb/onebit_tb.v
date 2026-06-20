`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 01/28/2026 04:35:06 PM
// Design Name: 
// Module Name: onebit_tb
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


module onebit_tb(

    );
    reg a;
    reg b;
    reg less_prev, greater_prev, equal_prev;

    wire less, greater, equal;
    onebit_wrapper uut(a, b, equal, equal_prev, greater, greater_prev, less, less_prev); // Check the order
    initial begin
    #40
    $finish;
    end
    initial begin
    #5
    a=1'b1; b=1'b1; less_prev = 1'b1; greater_prev=1'b0; equal_prev=1'b0;
    #5
    a=1'b0; b=1'b1;  less_prev = 1'b0; greater_prev=1'b1; equal_prev=1'b0;
    #5
    a=1'b1; b=1'b0;  less_prev = 1'b0; greater_prev=1'b0; equal_prev=1'b1;
    #5
    a=1'b0; b=1'b0; less_prev = 1'b0; greater_prev=1'b0; equal_prev=1'b1;
    end
    always @(less or greater or equal) begin
    $display("<%d> a=%b, b=%b, less=%b, greater=%b, equal=%b\n", $time, a, b, less, greater, equal);
    end
endmodule
