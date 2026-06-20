`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 01/28/2026 04:41:34 PM
// Design Name: 
// Module Name: thirtytwo_bit_comp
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


module thirtytwo_bit_comp(
    input [31:0] a,
    input [31:0] b,
    output less,
    output greater,
    output equal
    );
    wire [31:0] l;
    wire [31:0] g;
    wire [31:0] e;
    genvar i;
    onebitcomp mera_comp (a[31], b[31], 1'b0, 1'b0, 1'b1, l[31], g[31], e[31]);
    generate for (i=30; i>=0; i=i-1) begin: ripple
    onebitcomp my_comp (a[i], b[i], l[i+1], g[i+1], e[i+1], l[i], g[i], e[i]);
    end
    endgenerate
    assign less = l[0];
    assign greater = g[0];
    assign equal = e[0];
endmodule
