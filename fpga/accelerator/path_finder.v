// ============================================================
// CS220 Lab#10 - Assignment#3
// Graph Path Finding using Boolean Matrix Power
//
// Computes A^k using Boolean matrix multiplication.
// B[u][v] = 1 iff there is a path of length k from u to v.
//
// Boolean inner product: row u of B dot col v of A
//   = OR of (B[u][w] AND A_transposed[v][w]) for all w
//   = (B[u] & A_T[v]) != 0  =>  1  else 0
//
// Adjacency matrix A stored as 32 rows of 32-bit words.
// A[i] bit j = 1 => edge i->j exists.
//
// FSM States:
//   State 0: Load adjacency matrix (multi-cycle); also build A_transposed
//   State 1: Copy A -> B (1 cycle)
//   State 2-5: Compute C = B * A (4 cycles, 8 rows per cycle)
//   State 6: Copy C -> B; if path_length not reached, go to State 2
//   State 7: Wait / ARM cycle count
//   (State 8 renamed to 7 to match lab spec intent)
//
// Total computation cycles = 5*(k-1) + 1 (states 1..6)
// ============================================================

module path_finder (
    input  wire        clk,
    input  wire [4:0]  edge_source,   // slv_reg0
    input  wire [4:0]  edge_dest,     // slv_reg1
    input  wire        adjacency_val, // slv_reg2
    input  wire [4:0]  path_length,   // slv_reg3
    input  wire        input_done,    // slv_reg4
    input  wire [4:0]  start_vertex,  // slv_reg5
    input  wire [4:0]  end_vertex,    // slv_reg6
    input  wire        start_arm,     // slv_reg7
    input  wire        stop_arm,      // slv_reg8

    output reg         is_there_path, // base_addr+9
    output reg         done,          // base_addr+10
    output reg  [31:0] arm_cycles     // base_addr+11
);

    // --------------------------------------------------------
    // Storage: rows of 32-bit bitvectors
    // A[i][j] = bit j of A[i]
    // --------------------------------------------------------
    reg [31:0] A          [0:31];
    reg [31:0] B          [0:31];
    reg [31:0] C          [0:31];
    reg [31:0] A_transposed [0:31];

    // --------------------------------------------------------
    // FSM
    // --------------------------------------------------------
    reg [2:0] state;
    localparam S_LOAD  = 3'd0;
    localparam S_INIT  = 3'd1;   // B = A
    localparam S_MUL0  = 3'd2;   // rows 0..7
    localparam S_MUL1  = 3'd3;   // rows 8..15
    localparam S_MUL2  = 3'd4;   // rows 16..23
    localparam S_MUL3  = 3'd5;   // rows 24..31
    localparam S_NEXT  = 3'd6;   // B = C; check if done
    localparam S_ARM   = 3'd7;   // count ARM cycles

    reg [4:0] iteration;   // counts how many B*A multiplications done

    // --------------------------------------------------------
    // Output: combinational read of B[start_vertex][end_vertex]
    // --------------------------------------------------------
    always @(*) begin
        is_there_path = B[start_vertex][end_vertex];
    end

    // --------------------------------------------------------
    // Generate variables
    // --------------------------------------------------------
    genvar g;

    // --------------------------------------------------------
    // Generate: B = A copy  (State 1)
    // --------------------------------------------------------
    generate
        for (g = 0; g < 32; g = g + 1) begin : gen_init
            always @(posedge clk) begin
                if (state == S_INIT)
                    B[g] <= A[g];
            end
        end
    endgenerate

    // --------------------------------------------------------
    // Generate: C = B * A  (States 2-5, 8 rows each)
    //
    // C[u][v] = 1 if (B[u] & A_transposed[v]) != 0
    //
    // We compute all 32 columns for each of the 8 rows
    // assigned to this state in parallel.
    //
    // Each state handles rows [base..base+7].
    // For each of those rows u, and for all 32 columns v:
    //   C[u][v] = |(B[u] & A_transposed[v])
    // i.e., C[u] = { |(B[u]&AT[31]), ..., |(B[u]&AT[0]) }
    // --------------------------------------------------------

    // Helper: compute one row of C given B row and all AT rows
    // We use 32 parallel AND-reduction operations per row.

    // Rows 0-7: state S_MUL0
    generate
        for (g = 0; g < 8; g = g + 1) begin : gen_mul0
            integer col;
            always @(posedge clk) begin
                if (state == S_MUL0) begin : blk
                    integer col;
                    reg [31:0] new_row;
                    new_row = 32'd0;
                    for (col = 0; col < 32; col = col + 1)
                        if ((B[g] & A_transposed[col]) != 32'd0)
                            new_row[col] = 1'b1;
                    C[g] <= new_row;
                end
            end
        end
    endgenerate

    // Rows 8-15: state S_MUL1
    generate
        for (g = 8; g < 16; g = g + 1) begin : gen_mul1
            always @(posedge clk) begin
                if (state == S_MUL1) begin : blk
                    integer col;
                    reg [31:0] new_row;
                    new_row = 32'd0;
                    for (col = 0; col < 32; col = col + 1)
                        if ((B[g] & A_transposed[col]) != 32'd0)
                            new_row[col] = 1'b1;
                    C[g] <= new_row;
                end
            end
        end
    endgenerate

    // Rows 16-23: state S_MUL2
    generate
        for (g = 16; g < 24; g = g + 1) begin : gen_mul2
            always @(posedge clk) begin
                if (state == S_MUL2) begin : blk
                    integer col;
                    reg [31:0] new_row;
                    new_row = 32'd0;
                    for (col = 0; col < 32; col = col + 1)
                        if ((B[g] & A_transposed[col]) != 32'd0)
                            new_row[col] = 1'b1;
                    C[g] <= new_row;
                end
            end
        end
    endgenerate

    // Rows 24-31: state S_MUL3
    generate
        for (g = 24; g < 32; g = g + 1) begin : gen_mul3
            always @(posedge clk) begin
                if (state == S_MUL3) begin : blk
                    integer col;
                    reg [31:0] new_row;
                    new_row = 32'd0;
                    for (col = 0; col < 32; col = col + 1)
                        if ((B[g] & A_transposed[col]) != 32'd0)
                            new_row[col] = 1'b1;
                    C[g] <= new_row;
                end
            end
        end
    endgenerate

    // --------------------------------------------------------
    // Generate: B = C copy  (State 6)
    // --------------------------------------------------------
    generate
        for (g = 0; g < 32; g = g + 1) begin : gen_bc
            always @(posedge clk) begin
                if (state == S_NEXT)
                    B[g] <= C[g];
            end
        end
    endgenerate

    // --------------------------------------------------------
    // Main FSM sequential logic
    // --------------------------------------------------------
    always @(posedge clk) begin
        case (state)

            S_LOAD: begin
                done       <= 1'b0;
                arm_cycles <= 32'd0;
                if (!input_done) begin
                    if (adjacency_val) begin
                        // Set bit edge_dest in row edge_source of A
                        A[edge_source][edge_dest] <= 1'b1;
                        // Also update transposed: set bit edge_source in row edge_dest
                        A_transposed[edge_dest][edge_source] <= 1'b1;
                    end else begin
                        A[edge_source][edge_dest] <= 1'b0;
                        A_transposed[edge_dest][edge_source] <= 1'b0;
                    end
                end else begin
                    iteration <= 5'd1;  // first multiplication will produce A^2
                    state     <= S_INIT;
                end
            end

            S_INIT: begin
                // B = A already handled by generate block
                state <= S_MUL0;
            end

            S_MUL0: begin state <= S_MUL1; end
            S_MUL1: begin state <= S_MUL2; end
            S_MUL2: begin state <= S_MUL3; end
            S_MUL3: begin state <= S_NEXT; end

            S_NEXT: begin
                // B = C already handled by generate block
                if (iteration >= (path_length - 5'd1)) begin
                    // Completed path_length-1 multiplications => B = A^path_length
                    done  <= 1'b1;
                    state <= S_ARM;
                end else begin
                    iteration <= iteration + 5'd1;
                    state     <= S_MUL0;
                end
            end

            S_ARM: begin
                if (start_arm && !stop_arm)
                    arm_cycles <= arm_cycles + 32'd1;
            end

            default: state <= S_LOAD;
        endcase
    end

    // --------------------------------------------------------
    // Initialisation
    // --------------------------------------------------------
    integer init_i;
    initial begin
        state     = S_LOAD;
        done      = 1'b0;
        arm_cycles = 32'd0;
        iteration  = 5'd0;
        for (init_i = 0; init_i < 32; init_i = init_i + 1) begin
            A[init_i]            = 32'd0;
            A_transposed[init_i] = 32'd0;
            B[init_i]            = 32'd0;
            C[init_i]            = 32'd0;
        end
    end

endmodule
