`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 02/02/2026 02:43:52 PM
// Design Name: 
// Module Name: LEDcontroller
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


module LEDcontroller(
    input clk,
    input blink,
    input right,
    output reg [3:0] led
    );
    reg[31:0] counter;
    reg[1:0] state1=2'b00;
    
    reg[3:0] state=4'b0000;
    
    
    always @(posedge clk) begin
        counter <= (counter < 125000000 ) ? counter + 1 : 0;
        
        if(counter == 125000000) begin
            
               if (blink == 1'b1) begin
               led = state^4'b1111;  
               state = state^4'b1111;     
               end
               else if (blink == 1'b0)begin 
               
                if(right == 1'b0) begin
                       
                        state1 = (state1 < 4 ) ? state1 + 1 : 0;

                        
                        if(state1 == 2'b00) begin
                            led = 4'b0001; 
                        end 
                        else if(state1 == 2'b01) begin
                            led = 4'b0010; 
                        end
                        else if(state1 == 2'b10) begin
                            led = 4'b0100; 
                        end
                        else begin
                            led = 4'b1000; 
                        end
                        
                    end 
                    else begin
                        state1 = (state1 >= 0 ) ? state1 - 1 : 0;
                        if(state1 == 2'b00) begin
                            led = 4'b0001; 
                        end 
                        else if(state1 == 2'b01) begin
                            led = 4'b0010; 
                        end
                        else if(state1 == 2'b10) begin
                            led = 4'b0100; 
                        end
                        else begin
                            led = 4'b1000; 
                        end

                end
                end
       end
       
 
   end
    
endmodule














//if(blink==1'b1) begin 
//                    led <= state^4'b1111;
//                    state <= state^4'b1111;
//                    state1 = 2'b00;
//                    state2 = 2'b11;
//                 end   
//                 else
//                    led <= 4'b0001;
//                    if(right == 1'b0) begin
//                        led[state1] <= 1'b0;
//                        state1 <= (state1 < 4 ) ? state1 + 1 : 0;
//                        led[state1] <= 1'b1; 
//                        state2 <= 2'b11;
                        
//                    end 
//                    else begin
//                        led[state2] <= 1'b0;
//                        state2 <= (state2 >= 0 ) ? state2 - 1 : 3;
//                        led[state2] <= 1'b1; 
//                        state1 <= 2'b00;
