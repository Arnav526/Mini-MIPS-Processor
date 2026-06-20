`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 02/16/2026 02:44:35 PM
// Design Name: 
// Module Name: FiboGen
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


module FiboGen(
    input [5:0] n,
    input reset,
    input clock,
    output [31:0] out,
    output reg done
    );
    reg [31:0] curr,prev;
    wire [31:0] next;
    wire cout;
    reg [5:0] count;
    
    adder32 a1(curr,prev,1'b0,next,cout);
    
    assign out = curr;
    
    always @(posedge clock) begin
        if(reset) begin
            curr <= 1;
            prev <= 0;
            done <= 0; 
            count <= 0;
        end
        else if(!done) begin
            if(n<=1) begin
                curr <= (n==0)? 0 : 1;
                done <= 1;
            end
            else if(count<(n-1)) begin 
                prev <= curr;
                curr <= next;
                count <= count + 1;
            end
            else begin 
                done <= 1;
            end
        end
    
    end
    
    
endmodule
