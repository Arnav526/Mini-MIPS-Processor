`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 03/23/2026 02:13:27 PM
// Design Name: 
// Module Name: RegisterFile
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


module RegisterFile (
    input [4:0] read_addr1, input [4:0] read_addr2, 
    output [31:0] read_data1, output [31:0] read_data2, 
    input [4:0] write_addr, input [31:0] write_data, 
    input write_enable, input clk
);
    reg [31:0] regfile [0:31];
    assign read_data1 = (read_addr1 == 0) ? 32'b0 : regfile[read_addr1];
    assign read_data2 = (read_addr2 == 0) ? 32'b0 : regfile[read_addr2];

    always @(negedge clk) begin
        if (write_enable && (write_addr != 0)) begin
            regfile[write_addr] <= write_data;
        end
    end
endmodule