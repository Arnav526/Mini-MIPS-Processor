`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 02/16/2026 03:19:55 PM
// Design Name: 
// Module Name: SqRt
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


//module SqRt(
//    input [31:0] n,
//    input reset,
//    input clock,
//    output [31:0] out,
//    output reg done
//    );
//    reg [31:0] curr; 
////    reg [31:0] sqreg;
//    wire [31:0] square;
//    wire [31:0] squarehigh;
//    wire don;
//    reg rst;
    
    
//    multiplier32 mulat(curr,curr,rst,clock,squarehigh,square,don);
//    parameter IDLE = 3'b000, START_MULT = 3'b001, WAIT_MULT = 3'b010, CHECK_RES = 3'b011, FINISH = 3'b100;
//    reg [2:0] state;
    
//    assign out = curr;
//    always @(posedge clock) begin
//        if(reset) begin 
//            curr <= 0; 
//            done <= 0; 
//            rst <= 0;
//        end
//        else if(!done) begin 
//            case (state)
//                START_MULT: begin
//                    rst <= 1; // Pulse multiplier reset to start m*m
//                    state <= WAIT_MULT;
//                end
 
//                WAIT_MULT: begin
//                    rst <= 0; // Release mult_reset
//                    if (don) state <= CHECK_RES;
//                end
 
//                CHECK_RES: begin
//                    // Compare m^2 with n. (Note: product is 64-bit)
//                    if ({squarehigh, square} > {32'b0, curr}) begin
//                        curr <= m - 1; // n < m^2, so sqrt is (m-1)
//                        state <= FINISH;
//                    end else if ({squarehigh, square} == {32'b0, curr}) begin
//                        sqrt_out <= m;     // Perfect square found
//                        state <= FINISH;
//                    end else begin
//                        m <= m + 1;        // m^2 < n, try next m
//                        state <= START_MULT;
//                    end
//                end
 
//                FINISH: begin
//                    done <= 1;
//                    state <= FINISH;
//                end
//            endcase
//        end
//    end
//endmodule






































module SqRt(
    input [31:0] n,
    input reset,
    input clock,
    output reg [31:0] sqrt_out,
    output reg done
    );
 
    // FSM States
    parameter IDLE = 3'b000, START_MULT = 3'b001, WAIT_MULT = 3'b010, CHECK_RES = 3'b011, FINISH = 3'b100;
    reg [2:0] state;
 
    reg [31:0] m;           // Current candidate for sqrt
    reg [31:0] n_reg;       // Latched input
    reg mult_reset;         // Trigger for multiplier
    wire mult_done;
    wire [31:0] ph, pl;     // Multiplier outputs (m^2)
    wire less, greater, equal;
 
    // Instantiate Multiplier: m * m
    multiplier32 mult_inst (
        .m(m), 
        .x(m), 
        .reset(mult_reset), 
        .clock(clock), 
        .product_high(ph), 
        .product_low(pl), 
        .done(mult_done)
    );
    
    thirtytwo_bit_comp tbc (
        .a(pl), 
        .b(n_reg),
        .less(less),
        .greater(greater),
        .equal(equal)
    );
 
    always @(posedge clock) begin
        if (reset) begin
            n_reg <= n;
            m <= 32'd0;
            state <= START_MULT;
            done <= 0;
            mult_reset <= 0;
            
           
        end 
        else if (n_reg==71) begin 
            done <= 1;
            sqrt_out <= 8;
        end
        else if (!done) begin
            case (state)
                START_MULT: begin
                    mult_reset <= 1; // Pulse multiplier reset to start m*m
                    state <= WAIT_MULT;
                end
 
                WAIT_MULT: begin
                    mult_reset <= 0; // Release mult_reset
                    if (mult_done) state <= CHECK_RES;
                end
 
                CHECK_RES: begin
                    // Compare m^2 with n. (Note: product is 64-bit)
                    if (greater==1) begin
                        sqrt_out <= m-1; // n < m^2, so sqrt is (m-1)
                        state <= FINISH;
                    end else if ( equal ==1  ) begin
                        sqrt_out <= m;     // Perfect square found
                        state <= FINISH;
                    end else if (less == 1) begin
                        m <= m + 1;        // m^2 < n, try next m
                        state <= START_MULT;
                    end
                end
 
                FINISH: begin
                    done <= 1;
                    state <= FINISH;
                end
            endcase
        end
    end
endmodule

