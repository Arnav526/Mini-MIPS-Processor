`timescale 1ns / 1ps

//////////////////////////////////////////////////////////////////////////////////
// ADD / SUB MODULE (used by divider)
//////////////////////////////////////////////////////////////////////////////////
module addsub(
    input [31:0] a,
    input [31:0] b,
    input sub,
    output [31:0] sum,
    output sign
);
assign sum = sub ? (a - b) : (a + b);
assign sign = sum[31];
endmodule


//////////////////////////////////////////////////////////////////////////////////
// 32 BIT DIVIDER
//////////////////////////////////////////////////////////////////////////////////
module dividerthirtytwo(
    input clock, reset, start,
    input [31:0] dividend, divisor,
    output reg [31:0] quot, remain,
    output reg done
);
    reg [31:0] temp_quot, temp_remain;
    reg [5:0] count;
    
    always @(posedge clock or posedge reset) begin
        if (reset) begin
            done <= 0; count <= 0;
        end else if (start) begin
            temp_remain <= 0;
            temp_quot <= dividend;
            count <= 32;
            done <= 0;
        end else if (count > 0) begin
            // Shift-and-subtract algorithm (Restoring Division)
            if ({temp_remain[30:0], temp_quot[31]} >= divisor) begin
                temp_remain <= {temp_remain[30:0], temp_quot[31]} - divisor;
                temp_quot <= {temp_quot[30:0], 1'b1};
            end else begin
                temp_remain <= {temp_remain[30:0], temp_quot[31]};
                temp_quot <= {temp_quot[30:0], 1'b0};
            end
            count <= count - 1;
        end else if (count == 0 && !done) begin
            quot <= temp_quot;
            remain <= temp_remain;
            done <= 1;
        end
    end
endmodule


//////////////////////////////////////////////////////////////////////////////////
// 32 BIT SQUARE ROOT MODULE
//////////////////////////////////////////////////////////////////////////////////
module sqrt32(
    input clock,
    input reset,
    input start,           // Added start signal to trigger calculation
    input [31:0] n,
    output reg [31:0] root,
    output reg done
);

    reg [31:0] low, high, mid;
    reg [63:0] mid_sq;
    reg [1:0] state;

    parameter IDLE   = 2'd0,
              CALC   = 2'd1,
              FINISH = 2'd2;

    always @(posedge clock or posedge reset) begin
        if (reset) begin
            state <= IDLE;
            root  <= 0;
            done  <= 0;
        end
        else begin
            case(state)
                IDLE: begin
                    done <= 0;
                    if (start) begin
                        low   <= 0;
                        high  <= 32'd65535;
                        state <= CALC;
                    end
                end

                CALC: begin
                    if (low <= high) begin
                        // Using a temporary wire for mid calculation can 
                        // sometimes help, but keeping it inside the reg flow:
                        mid    = (low + high) >> 1; 
                        mid_sq = mid * mid;

                        if (mid_sq == n) begin
                            root  <= mid;
                            state <= FINISH;
                        end
                        else if (mid_sq < n) begin
                            root <= mid; // Update best guess (floor)
                            low  <= mid + 1;
                        end
                        else begin
                            high <= mid - 1;
                        end
                    end
                    else begin
                        state <= FINISH;
                    end
                end

                FINISH: begin
                    done  <= 1;
                    state <= IDLE; // Return to IDLE to wait for next 'start'
                end
                
                default: state <= IDLE;
            endcase
        end
    end

endmodule



//////////////////////////////////////////////////////////////////////////////////
// TOP MODULE : PRIMALITY TEST
//////////////////////////////////////////////////////////////////////////////////
module primality_test(
    input [31:0] n,
    input reset,
    input clock,
    input start,
    output reg is_prime,
    output reg done
);

    reg [31:0] divisor_reg;
    reg [2:0] state;
    reg start_sqrt, start_div;
    
    wire [31:0] sqrt_n;
    wire sqrt_done, div_done;
    wire [31:0] remainder;

    parameter IDLE=0, S_SQRT=1, S_DIV=2, S_CHECK=3, S_FINISH=4;

    sqrt32 sqrt_inst(.clock(clock), .reset(reset), .start(start_sqrt), .n(n), .root(sqrt_n), .done(sqrt_done));
    dividerthirtytwo div_inst(.clock(clock), .reset(reset), .start(start_div), .dividend(n), .divisor(divisor_reg), .remain(remainder), .done(div_done));

    always @(posedge clock or posedge reset) begin
        if (reset) begin
            state <= IDLE;
            done <= 0;
            is_prime <= 0;
            start_sqrt <= 0;
            start_div <= 0;
        end else begin
            case (state)
                IDLE: begin
                    done <= 0;
                    if (start) begin
                        if (n < 2) begin is_prime <= 0; state <= S_FINISH; end
                        else if (n == 2 || n == 3) begin is_prime <= 1; state <= S_FINISH; end
                        else if (n[0] == 0) begin is_prime <= 0; state <= S_FINISH; end // Even optimization
                        else begin
                            divisor_reg <= 3; // Start checking from 3
                            start_sqrt <= 1;
                            state <= S_SQRT;
                        end
                    end
                end

                S_SQRT: begin
                    start_sqrt <= 0;
                    if (sqrt_done) state <= S_DIV;
                end

                S_DIV: begin
                    start_div <= 1; // Trigger the divider
                    state <= S_CHECK;
                end

                S_CHECK: begin
                    start_div <= 0;
                    if (div_done) begin
                        if (remainder == 0) begin
                            is_prime <= 0;
                            state <= S_FINISH;
                        end else if (divisor_reg >= sqrt_n) begin
                            is_prime <= 1;
                            state <= S_FINISH;
                        end else begin
                            divisor_reg <= divisor_reg + 2; // Check odd numbers only
                            state <= S_DIV; 
                        end
                    end
                end

                S_FINISH: begin
                    done <= 1;
                    if (!start) state <= IDLE;
                end
            endcase
        end
    end
endmodule