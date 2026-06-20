`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 02/02/2026 10:42:51 AM
// Design Name: 
// Module Name: adder32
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


module adder32(
    input [31:0] a,
    input [31:0] b,
    input cin,
    output [31:0] sum,
    output cout
    );
    wire[31:0] c;
    genvar i;
    fulladder fa0(a[0],b[0], 1'b0, sum[0], c[0]);
    generate for(i=1;i<32;i=i+1) begin: ripple
        fulladder fa(a[i],b[i],c[i-1],sum[i],c[i]);
    end
    endgenerate
    assign cout = c[31];
endmodule
