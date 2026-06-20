`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 02/02/2026 10:49:34 AM
// Design Name: 
// Module Name: adder64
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


module adder64(
    input [31:0] a_low,
    input [31:0] a_high,
    input [31:0] b_low,
    input [31:0] b_high,
    output [31:0] sum_low,
    output [31:0] sum_high,
    output carry
    );
    wire c;
    adder32 at0(a_low,b_low, 1'b0, sum_low, c);
    adder32 at1(a_high,b_high, c, sum_high, carry);
    
endmodule
