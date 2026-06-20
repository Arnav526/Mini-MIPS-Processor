`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 03/09/2026 10:35:54 AM
// Design Name: 
// Module Name: primality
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

module fulladder(
    input a,
    input b,
    input cin,
    output sum,
    output cout
    );
    assign {cout, sum} = a + b + cin;
endmodule

module adder32(
    input [31:0] a,
    input [31:0] b,
    input cin,
    output [31:0] sum,
    output cout
    );
    
    wire [32:0] c_chain;
    assign c_chain[0] = cin;
    
    genvar i;
    generate
        for(i=0; i<32; i=i+1) begin : loop_adder
            fulladder fa(
                .a(a[i]),
                .b(b[i]),
                .cin(c_chain[i]),
                .sum(sum[i]),
                .cout(c_chain[i+1])
            );
        end
    endgenerate
    
    assign cout = c_chain[32];
    
endmodule

module modified_adder_subtractor(
    input [31:0] a,
    input [31:0] b,
    input sub,
    output [31:0] result,
    output sign,      // To detect stopping criterion
    output is_neg     // Helper signal indicating subtraction underflow (unsigned)
    );

    wire [31:0] b_operand;
    wire [31:0] sum_internal;
    wire cout;

    // 2's complement logic for subtraction
    assign b_operand = b ^ {32{sub}};
    
    adder32 u_adder (
        .a(a),
        .b(b_operand),
        .cin(sub),
        .sum(sum_internal),
        .cout(cout)
    );

    // LOGIC FOR "NEGATIVE":
    // Since inputs are unsigned[cite: 39], a "negative" result in subtraction (a - b)
    // occurs if a < b. In a 32-bit adder/subtractor, this corresponds to cout == 0 (Borrow).
    // The manual asks for "Sign bit" (bit 31), but for full 32-bit unsigned range, 
    // relying on cout is safer. However, adhering to "Output the sign bit":
    assign sign = sum_internal[31]; 
    
    // We use cout to strictly determine if a < b for the MUX logic. 
    // If sub=1 and cout=0, it means we borrowed (underflow/negative).
    assign is_neg = sub & (~cout); 

    // MUX Logic: "If result is negative, output a... opposed to a-b" 
    assign result = (is_neg) ? a : sum_internal;

endmodule


module divider(
    input [31:0] dividend,
    input [31:0] divisor,
    input reset,
    input clk,
    output reg [31:0] quotient,
    output reg [31:0] remainder,
    output reg done
    );

    // Internal Registers
    reg [31:0] div_reg;     // Holds current dividend/remainder
    reg [31:0] q_reg;       // Counts iterations
    reg active;             // State flag
    
    // Wires for the subtractor
    wire [31:0] sub_result;
    wire sign_out; // From adder (unused in logic if we use is_neg, but required by spec)
    wire is_neg;   // Signal that subtraction failed (a < b)

    // Instantiate Modified Adder/Subtractor
    // Inputs: a = current dividend, b = divisor, sub = 1
    modified_adder_subtractor u_sub (
        .a(div_reg),
        .b(divisor),     // Divisor stays constant [cite: 43]
        .sub(1'b1),      // Always subtracting [cite: 40]
        .result(sub_result),
        .sign(sign_out),
        .is_neg(is_neg)
    );

    always @(posedge clk) begin
        if (reset) begin
            // Reset State [cite: 58]
            // Initialize registers. "Division begins only when reset is 0" [cite: 59]
            // We load the initial values here.
            div_reg <= dividend;
            q_reg <= 0;
            quotient <= 0;
            remainder <= 0;
            done <= 0;
            active <= 0;
            
            // Handle Special Cases immediately upon load 
            if (divisor == 0) begin
                quotient <= 32'hFFFFFFFF; // 2^32 - 1
                remainder <= 0;
                done <= 1;
            end
            else if (divisor == 1) begin
                quotient <= dividend;
                remainder <= 0;
                done <= 1;
            end
        end
        else if (!done) begin
            // Division Operation (reset is 0 and not done)
            
            // Check stopping criterion: "result becomes negative" [cite: 40]
            if (is_neg) begin
                // Stop!
                // Quotient is count. Remainder is the PREVIOUS dividend (preserved by MUX in modifier).
                quotient <= q_reg;
                remainder <= sub_result; // sub_result is 'a' because is_neg is high
                done <= 1;
            end
            else begin
                // Continue Iterating
                // "Subtraction result... becomes new dividend" [cite: 42]
                div_reg <= sub_result; 
                q_reg <= q_reg + 1;
            end
        end
    end

endmodule


module adder64(input [63:0] a, input [63:0] b, input cin, output [63:0] sum, output cout);
    wire [63:0] c;
    genvar i;
    generate
        fulladder fa0(a[0], b[0], cin, sum[0], c[0]);
        for(i=1; i<64; i=i+1) begin: ripple
            fulladder fa(a[i], b[i], c[i-1], sum[i], c[i]);
        end
    endgenerate
    assign cout = c[63];
endmodule
 
module multiplier32(
    input [31:0] m, input [31:0] x, input reset, input clock,
    output [31:0] product_high, output [31:0] product_low, output reg done
    );
    reg [63:0] p_reg;
    reg [31:0] count, abs_x;
    reg x_sign;
    wire [31:0] calc_abs_x = (x ^ {32{x[31]}}) + {31'b0, x[31]};
    wire [63:0] adder_out, final_p;
    
    adder64 main_adder (.a(p_reg), .b({{32{m[31]}}, m}), .cin(1'b0), .sum(adder_out), .cout());
    adder64 sign_adj_adder (.a(p_reg ^ {64{x_sign}}), .b({63'b0, x_sign}), .cin(1'b0), .sum(final_p), .cout());
 
    assign {product_high, product_low} = p_reg;
 
    always @(posedge clock) begin
        if (reset) begin
            done <= 0; x_sign <= x[31]; abs_x <= calc_abs_x;
            if (calc_abs_x == 0) begin p_reg <= 64'b0; done <= 1; end
            else begin p_reg <= {{32{m[31]}}, m}; count <= 1; 
                if (calc_abs_x == 1) begin
                    p_reg <= (x[31]) ? ((~{{32{m[31]}}, m}) + 1) : {{32{m[31]}}, m};
                    done <= 1;
                end
            end
        end 
        else if (!done) begin
            if (count < abs_x) begin p_reg <= adder_out; count <= count + 1; end
            else begin p_reg <= final_p; done <= 1; end
        end
    end
endmodule


module sqrt32(
    input [31:0] n,
    input reset,
    input clock,
    output reg [31:0] root,
    output reg done
    );

    // Internal registers for the outer loop
    reg [31:0] m;
    reg mult_reset;
    
    // Wires to connect to the Lab 4 multiplier
    wire [31:0] p_high;
    wire [31:0] p_low;
    wire mult_done;

    // State machine encoding using wires
    reg [2:0] state;
    wire [2:0] INIT;
    wire [2:0] START_MULT;
    wire [2:0] WAIT_MULT;
    wire [2:0] CHECK;
    wire [2:0] DONE_STATE;

    assign INIT       = 3'b000;
    assign START_MULT = 3'b001;
    assign WAIT_MULT  = 3'b010;
    assign CHECK      = 3'b011;
    assign DONE_STATE = 3'b100;

    //[cite_start]// Instantiate the 32-bit Multiplier from Lab 4 [cite: 224]
    multiplier32 u_mult(
        .m(m),
        .x(m),
        .reset(mult_reset),
        .clock(clock),
        .product_high(p_high),
        .product_low(p_low),
        .done(mult_done)
    );

    always @(posedge clock) begin
        if (reset) begin
            // Reset state: initialize variables
            m <= 0;
            root <= 0;
            done <= 0;
            mult_reset <= 1; // Hold multiplier in reset
            state <= INIT;
        end 
        else begin
            case (state)
                INIT: begin
                    //[cite_start]// Outer iteration begins [cite: 233]
                    m <= 0;
                    mult_reset <= 1; 
                    done <= 0;
                    state <= START_MULT;
                end
                
                START_MULT: begin
                    // Release the multiplier reset to start inner iteration
                    mult_reset <= 0; 
                    state <= WAIT_MULT;
                end
                
                WAIT_MULT: begin
                    //[cite_start]// Inner iterations conclude when multiplier sets its done output [cite: 234]
                    if (mult_done) begin
                        state <= CHECK;
                    end
                end
                
                CHECK: begin
                    //[cite_start]// Compare m^2 against n [cite: 235]
                    if ({p_high, p_low} == {32'b0, n}) begin
                        // Exact square root found
                        root <= m;
                        done <= 1;
                        state <= DONE_STATE;
                    end 
                    else if ({p_high, p_low} > {32'b0, n}) begin
                        //[cite_start]// Overshot n, so the integer part is the previous m [cite: 223]
                        root <= m - 1;
                        done <= 1;
                        state <= DONE_STATE;
                    end 
                    else begin
                        //[cite_start]// m^2 < n, so increment m by one and repeat [cite: 221]
                        m <= m + 1;
                        mult_reset <= 1; //[cite_start]// Reset multiplier for the new outer iteration [cite: 235]
                        state <= START_MULT;
                    end
                end
                
                DONE_STATE: begin
                    // Latch the done signal
                    done <= 1;
                end
                
                default: state <= INIT;
            endcase
        end
    end
endmodule


module primality(
    input [31:0] n,
    input reset,
    input clock,
    output reg is_prime,
    output reg done
    );

    // -------------------------------------------------------------------------
    // Internal Wires and Registers
    // -------------------------------------------------------------------------
    
    // Signals for the Square Root Module
    reg sqrt_reset;
    wire [31:0] sqrt_root;
    wire sqrt_done;

    // Signals for the Divider Module
    reg div_reset;
    reg [31:0] divisor_reg;
    wire [31:0] div_quotient; // Unused in logic, but needed for module binding
    wire [31:0] div_remainder;
    wire div_done;

    // State Machine definition using localparam
    reg [2:0] state;
    localparam INIT        = 3'd0;
    localparam START_SQRT  = 3'd1;
    localparam WAIT_SQRT   = 3'd2;
    localparam CHECK_EDGE  = 3'd3;
    localparam START_DIV   = 3'd4;
    localparam WAIT_DIV    = 3'd5;
    localparam CHECK_DIV   = 3'd6;
    localparam DONE_STATE  = 3'd7;

    // -------------------------------------------------------------------------
    // Module Instantiations
    // -------------------------------------------------------------------------

    // Instantiate Square Root Module (Assignment #2)
    sqrt32 u_sqrt(
        .n(n),
        .reset(sqrt_reset),
        .clock(clock),
        .root(sqrt_root),
        .done(sqrt_done)
    );

    // Instantiate Divider Module (Lab #4)
    divider u_div(
        .dividend(n),
        .divisor(divisor_reg),
        .reset(div_reset),
        .clk(clock),         // Ensure this matches your divider's clock port name (e.g., clk vs clock)
        .quotient(div_quotient),
        .remainder(div_remainder),
        .done(div_done)
    );

    // -------------------------------------------------------------------------
    // State Machine
    // -------------------------------------------------------------------------

    always @(posedge clock) begin
        if (reset) begin
            // Reset all state and control signals
            state <= INIT;
            is_prime <= 0;
            done <= 0;
            sqrt_reset <= 1;
            div_reset <= 1;
            divisor_reg <= 2; // Step 2 starts dividing from 2
        end 
        else begin
            case (state)
                INIT: begin
                    // Prepare to start the square root calculation
                    sqrt_reset <= 1;
                    div_reset <= 1;
                    divisor_reg <= 2;
                    done <= 0;
                    is_prime <= 0;
                    state <= START_SQRT;
                end

                START_SQRT: begin
                    // Release reset to start Step 1 (square root)
                    sqrt_reset <= 0;
                    state <= WAIT_SQRT;
                end

                WAIT_SQRT: begin
                    // Wait for the square root to finish
                    if (sqrt_done) begin
                        state <= CHECK_EDGE;
                    end
                end

                CHECK_EDGE: begin
                    // Handle edge cases immediately before doing any division
                    // 0 and 1 are not prime.
                    if (n < 2) begin
                        is_prime <= 0;
                        done <= 1;
                        state <= DONE_STATE;
                    end
                    // If the divisor (2) is strictly greater than the root 
                    // (which happens for n=2 and n=3 since root=1), it is prime.
                    else if (divisor_reg > sqrt_root) begin
                        is_prime <= 1;
                        done <= 1;
                        state <= DONE_STATE;
                    end
                    // Otherwise, n >= 4. We must proceed to Step 2 (division).
                    else begin
                        state <= START_DIV;
                    end
                end

                START_DIV: begin
                    // Reset the divider to prepare for the next divisor
                    div_reset <= 1;
                    state <= WAIT_DIV;
                end

                WAIT_DIV: begin
                    // Release the divider reset to start division inner loop
                    div_reset <= 0;
                    // Wait for the division inner iterations to conclude
                    if (div_done && !div_reset) begin
                        state <= CHECK_DIV;
                    end
                end

                CHECK_DIV: begin
                    // Step 2: Check if remainder is zero
                    if (div_remainder == 0) begin
                        // Found a clean division, n is not prime
                        is_prime <= 0;
                        done <= 1;
                        state <= DONE_STATE;
                    end 
                    else if (divisor_reg == sqrt_root) begin
                        // Reached the maximum limit (integer part of square root) 
                        // without finding a zero remainder. n is prime!
                        is_prime <= 1;
                        done <= 1;
                        state <= DONE_STATE;
                    end 
                    else begin
                        // Remainder was not zero, increment the divisor and repeat outer loop
                        divisor_reg <= divisor_reg + 1;
                        state <= START_DIV;
                    end
                end

                DONE_STATE: begin
                    // Keep outputs latched
                    done <= 1;
                end

                default: state <= INIT;
            endcase
        end
    end

endmodule