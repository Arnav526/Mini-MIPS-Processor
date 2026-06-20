// ============================================================
// CS220 Lab#10 - Assignment#2
// Matrix-Vector Multiplication Accelerator
// Module: mat_vec_mul
//
// Computes y = M * x  where M is 16x16 and x is 16x1.
// Each element y[i] = inner_product(M[i], x)
//
// FSM States:
//   State 0  : Load M and x (multi-cycle)
//   State 1  : Copy M[current_row] -> v  (1 cycle)
//   State 2  : w[i] = v[i] * x[i]        (1 cycle, parallel)
//   State 3-6: Reduction tree on w        (4 cycles)
//   State 7  : y[current_row] = reduction result;
//              increment row; if not last go to State 1
//   State 8  : Count ARM cycles
// ============================================================

module mat_vec_mul (
    input  wire        clk,
    input  wire [3:0]  row_id,     // slv_reg0
    input  wire [3:0]  col_id,     // slv_reg1
    input  wire [31:0] value,      // slv_reg2
    input  wire        vector_id,  // slv_reg3 : 0=M, 1=x
    input  wire        input_done, // slv_reg4
    input  wire [3:0]  index,      // slv_reg5 : index into output y
    input  wire        start_arm,  // slv_reg6
    input  wire        stop_arm,   // slv_reg7

    output reg  [31:0] y_out,      // base_addr+8  : y[index]
    output reg         done,       // base_addr+9
    output reg  [31:0] arm_cycles  // base_addr+10
);

    // --------------------------------------------------------
    // Internal storage
    // --------------------------------------------------------
    reg [31:0] M [0:15][0:15];
    reg [31:0] x [0:15];
    reg [31:0] y [0:15];
    reg [31:0] v [0:15];
    reg [31:0] w [0:15];

    // Reduction intermediates for 16 elements (4 levels)
    reg [31:0] red1 [0:7];
    reg [31:0] red2 [0:3];
    reg [31:0] red3 [0:1];
    // Final sum from red3[0]+red3[1] => y[current_row]

    // --------------------------------------------------------
    // Row counter
    // --------------------------------------------------------
    reg [3:0] current_row;

    // --------------------------------------------------------
    // FSM
    // --------------------------------------------------------
    reg [3:0] state;
    localparam S_LOAD  = 4'd0;
    localparam S_COPY  = 4'd1;
    localparam S_MUL   = 4'd2;
    localparam S_RED1  = 4'd3;
    localparam S_RED2  = 4'd4;
    localparam S_RED3  = 4'd5;
    localparam S_RED4  = 4'd6;
    localparam S_STORE = 4'd7;
    localparam S_ARM   = 4'd8;

    genvar i;

    // --------------------------------------------------------
    // Sequential FSM
    // --------------------------------------------------------
    always @(posedge clk) begin
        case (state)

            // --------------------------------------------------
            // STATE 0: Accept M and x inputs
            // --------------------------------------------------
            S_LOAD: begin
                done      <= 1'b0;
                arm_cycles <= 32'd0;
                if (!input_done) begin
                    if (vector_id == 1'b0)
                        M[row_id][col_id] <= value;
                    else
                        x[row_id] <= value;
                end else begin
                    current_row <= 4'd0;
                    state       <= S_COPY;
                end
            end

            // --------------------------------------------------
            // STATE 1: Copy M[current_row] into v
            // --------------------------------------------------
            S_COPY: begin
                state <= S_MUL;
            end

            // --------------------------------------------------
            // STATE 2: w[i] = v[i] * x[i]  (parallel via generate)
            // --------------------------------------------------
            S_MUL: begin
                state <= S_RED1;
            end

            // --------------------------------------------------
            // STATE 3-6: Reduction tree
            // --------------------------------------------------
            S_RED1: begin state <= S_RED2; end
            S_RED2: begin state <= S_RED3; end
            S_RED3: begin state <= S_RED4; end

            S_RED4: begin
                // Final level: 2 elements -> 1
                // Store into y[current_row] happens in S_STORE
                state <= S_STORE;
            end

            // --------------------------------------------------
            // STATE 7: Store result; advance row or finish
            // --------------------------------------------------
            S_STORE: begin
                y[current_row] <= red3[0] + red3[1];
                if (current_row == 4'd15) begin
                    done  <= 1'b1;
                    state <= S_ARM;
                end else begin
                    current_row <= current_row + 4'd1;
                    state       <= S_COPY;
                end
            end

            // --------------------------------------------------
            // STATE 8: Count ARM cycles
            // --------------------------------------------------
            S_ARM: begin
                if (start_arm && !stop_arm)
                    arm_cycles <= arm_cycles + 32'd1;
            end

            default: state <= S_LOAD;
        endcase
    end

    // --------------------------------------------------------
    // Output: y[index] asynchronously driven from y array
    // --------------------------------------------------------
    always @(*) begin
        y_out = y[index];
    end

    // --------------------------------------------------------
    // Generate: Copy M[current_row] -> v  (State 1)
    // --------------------------------------------------------
    generate
        for (i = 0; i < 16; i = i + 1) begin : gen_copy
            always @(posedge clk) begin
                if (state == S_COPY)
                    v[i] <= M[current_row][i];
            end
        end
    endgenerate

    // --------------------------------------------------------
    // Generate: Multiply  w[i] = v[i] * x[i]  (State 2)
    // --------------------------------------------------------
    generate
        for (i = 0; i < 16; i = i + 1) begin : gen_mul
            always @(posedge clk) begin
                if (state == S_MUL)
                    w[i] <= v[i] * x[i];
            end
        end
    endgenerate

    // --------------------------------------------------------
    // Generate: Reduction level 1 — 8 pairs  (State 3)
    // red1[k] = w[2k] + w[2k+1]
    // --------------------------------------------------------
    generate
        for (i = 0; i < 8; i = i + 1) begin : gen_red1
            always @(posedge clk) begin
                if (state == S_RED1)
                    red1[i] <= w[2*i] + w[2*i+1];
            end
        end
    endgenerate

    // --------------------------------------------------------
    // Generate: Reduction level 2 — 4 pairs  (State 4)
    // --------------------------------------------------------
    generate
        for (i = 0; i < 4; i = i + 1) begin : gen_red2
            always @(posedge clk) begin
                if (state == S_RED2)
                    red2[i] <= red1[2*i] + red1[2*i+1];
            end
        end
    endgenerate

    // --------------------------------------------------------
    // Generate: Reduction level 3 — 2 pairs  (State 5)
    // --------------------------------------------------------
    generate
        for (i = 0; i < 2; i = i + 1) begin : gen_red3
            always @(posedge clk) begin
                if (state == S_RED3)
                    red3[i] <= red2[2*i] + red2[2*i+1];
            end
        end
    endgenerate

    // Final add red3[0]+red3[1] happens in S_STORE above.

    // --------------------------------------------------------
    // Initial state
    // --------------------------------------------------------
    initial begin
        state       = S_LOAD;
        done        = 1'b0;
        arm_cycles  = 32'd0;
        current_row = 4'd0;
        y_out       = 32'd0;
    end

endmodule
