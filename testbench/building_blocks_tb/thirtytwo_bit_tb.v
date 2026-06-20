`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 01/28/2026 04:45:21 PM
// Design Name: 
// Module Name: thirtytwo_bit_tb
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


module thirtytwo_bit_tb(

    );
    reg [31:0] a;
        reg [31:0] b;

    wire less, greater, equal;
    thirtytwo_bit_wrapper uut(a, b, equal, greater, less); // Check the order
    initial begin
    #400
    $finish;
    end
    initial begin
    #15
    a=32'd10; b=32'd9;
    #15
    a=32'd6; b=32'd7;
    #15
    a=32'b1; b=32'b0;
    #15
    a=32'b0; b=32'b10;
    end
    always @(less or greater or equal) begin
    $display("<%d> a=%d, b=%d, less=%b, greater=%b, equal=%b\n", $time, a, b, less, greater, equal);
    end
endmodule
