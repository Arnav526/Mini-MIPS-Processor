`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 01/28/2026 02:22:37 PM
// Design Name: 
// Module Name: five_bit_adder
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


module five_bit_adder(
    input [4:0] a,
    input [4:0] b,
    output [4:0] sum,
    output carry
    );
    wire [3:0] cout;
    fulladder fa0(a[0], b[0], 1'b0, sum[0], cout[0]); fulladder fa1(a[1], b[1], cout[0], sum[1], cout[1]);fulladder fa2(a[2], b[2], cout[1], sum[2], cout[2]);fulladder fa3(a[3], b[3], cout[2], sum[3], cout[3]);fulladder fa4(a[4], b[4], cout[3], sum[4], carry);
endmodule
