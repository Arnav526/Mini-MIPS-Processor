`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 01/19/2026 03:36:38 PM
// Design Name: 
// Module Name: fulladder_tb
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


module fulladder_tb(
    
    );
    reg A0, B0, CIN, A1, B1;
    wire S1, S0, COUT;
    TopDesign_wrapper uut(A0,A1,B0,B1,CIN,COUT,S0,S1); // Check the order
    initial begin
    #100
    $finish;
    end
    initial begin
    CIN = 0;
    A1 = 0; A0 = 0; B1 = 0; B0 = 0;
    #15
    A1 = 1; A0 = 0; B1 = 0; B0 = 1;
    #15
    A1 = 1; A0 = 1;
    #15
    B1 = 1; B0 = 1;
    end
    always @(S1 or S0 or COUT) begin
    $display("<%d> A0=%b, B0=%b, A1=%b, B1=%b, CIN=%b, S0=%b, S1=%b, COUT=%b\n", $time, A0, A1, B0, B1, CIN, S0, S1, COUT);
    end
endmodule
