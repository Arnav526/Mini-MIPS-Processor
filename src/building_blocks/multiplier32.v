module fulladder(
    input a,
    input b,
    input cin,
    output sum,
    output cout
    );
    assign {cout, sum} = a + b + cin;
endmodule

module adder64(
    input [63:0] a,
    input [63:0] b,
    input cin,
    output [63:0] sum,
    output cout
    );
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
    input [31:0] m,
    input [31:0] x,
    input reset,
    input clock,
    output [31:0] product_high,
    output [31:0] product_low,
    output reg done
    );

    reg [63:0] p_reg;
    reg [31:0] count;
    reg [31:0] abs_x;
    reg x_sign;
    
    wire [31:0] calc_abs_x;
    wire [63:0] adder_out;
    wire [63:0] final_p;
    wire adder_cout;

    assign calc_abs_x = (x ^ {32{x[31]}}) + {31'b0, x[31]};

    adder64 main_adder (
        .a(p_reg),
        .b({{32{m[31]}}, m}),
        .cin(1'b0),
        .sum(adder_out),
        .cout(adder_cout)
    );

    adder64 sign_adj_adder (
        .a(p_reg ^ {64{x_sign}}),
        .b({63'b0, x_sign}),
        .cin(1'b0),
        .sum(final_p),
        .cout()
    );

    assign product_high = p_reg[63:32];
    assign product_low = p_reg[31:0];

    always @(posedge clock) begin
        if (reset) begin
            done <= 0;
            x_sign <= x[31];
            abs_x <= calc_abs_x;
            
            if (calc_abs_x == 0) begin
                p_reg <= 64'b0;
                done <= 1;
            end else begin
                p_reg <= {{32{m[31]}}, m};
                count <= 1;
                if (calc_abs_x == 1) begin
                    p_reg <= (calc_abs_x == 1 && x[31]) ? ((~{{32{m[31]}}, m}) + 1) : {{32{m[31]}}, m};
                    done <= 1;
                end
            end
        end 
        else if (!done) begin
            if (count < abs_x) begin
                p_reg <= adder_out;
                count <= count + 1;
            end else begin
                p_reg <= final_p;
                done <= 1;
            end
        end
    end
endmodule
