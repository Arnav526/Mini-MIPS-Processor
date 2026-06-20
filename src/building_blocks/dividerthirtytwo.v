`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 02/09/2026 04:35:25 PM
// Design Name: 
// Module Name: dividerthirtytwo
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


module dividerthirtytwo(
    input [31:0] dividend,
    input [31:0] divisor,
    input reset,
    input clock,
    output [31:0] quot,
    output [31:0] remain,
    output reg done
    );

    reg [31:0] remain_reg;
    reg [31:0] quot_reg;
    
    wire [31:0] sub_out;
    wire sub_sign;

    addsub a1 (
        .a(remain_reg), 
        .b(divisor), 
        .sub(1'b1), 
        .sum(sub_out), 
        .sign(sub_sign)
    );

    assign quot = quot_reg;
    assign remain  = remain_reg;

    always @(posedge clock) begin
        if (reset) begin
            done <= 0;
            if (divisor == 32'b0) begin
                remain_reg <= 0;
                quot_reg <= 32'hFFFFFFFF;
                done <= 1;
            end 
            else if (divisor == 32'b1) begin
                remain_reg <= 0;
                quot_reg <= dividend;
                done <= 1;
            end 
            else begin
                remain_reg <= dividend;
                quot_reg <= 0;
            end
        end 
        else if (!done) begin
            if (sub_sign == 1'b1) begin
                done <= 1; 
            end else begin
                remain_reg <= sub_out;
                quot_reg <= quot_reg + 1;
            end
        end
    end
endmodule
