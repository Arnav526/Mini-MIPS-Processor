`timescale 1ns / 1ps

module vec_add_reduce (
    input wire clk,             // [S_AXI_ACLK]
    input wire [8:0] index,     // [slv_reg0]
    input wire [31:0] value,    // [slv_reg1]
    input wire vector_id,       // [slv_reg2]
    input wire input_done,      // [slv_reg3]
    input wire start_arm,       // [slv_reg4]
    input wire stop_arm,        // [slv_reg5]
    output reg [31:0] reduction_result, // [base_addr+6]
    output reg done,            // [base_addr+7]
    output reg [31:0] arm_cycles // [base_addr+8]
);

    // Internal Memory Vectors
    reg [31:0] v0 [0:511];
    reg [31:0] v1 [0:511];
    reg [31:0] v2 [0:511];

    reg [3:0] state;

    initial begin
        state = 0;
        done = 0;
        arm_cycles = 0;
    end

    // FSM Control Block
    always @(posedge clk) begin
        case (state)
            0: begin // State#0: Accept inputs
                if (vector_id == 0) v0[index] <= value;
                else v1[index] <= value;
                if (input_done) state <= 1;
            end
            1: state <= 2;  // State#1: Vector addition
            2: state <= 3;  // State#2-10: Reduction tree
            3: state <= 4;
            4: state <= 5;
            5: state <= 6;
            6: state <= 7;
            7: state <= 8;
            8: state <= 9;
            9: state <= 10;
            10: begin // End of reduction
                reduction_result <= v2[0];
                done <= 1;
                if (start_arm) state <= 11;
            end
            11: begin // State#11: Count ARM cycles
                if (!stop_arm) arm_cycles <= arm_cycles + 1;
            end
            default: state <= 0;
        endcase
    end

    // Parallel Arithmetic Operations via Generate Loops
    genvar i;
    generate
        // Cycle 1: Add v0 and v1
        for (i = 0; i < 512; i = i + 1) begin : add_loop
            always @(posedge clk) begin
                if (state == 1) v2[i] <= v0[i] + v1[i];
            end
        end

        // Cycle 2-10: 9-Level Reduction Tree
        for (i = 0; i < 256; i = i + 1) begin : red_256
            always @(posedge clk) if (state == 2) v2[i] <= v2[2*i] + v2[2*i+1];
        end
        for (i = 0; i < 128; i = i + 1) begin : red_128
            always @(posedge clk) if (state == 3) v2[i] <= v2[2*i] + v2[2*i+1];
        end
        for (i = 0; i < 64; i = i + 1) begin : red_64
            always @(posedge clk) if (state == 4) v2[i] <= v2[2*i] + v2[2*i+1];
        end
        for (i = 0; i < 32; i = i + 1) begin : red_32
            always @(posedge clk) if (state == 5) v2[i] <= v2[2*i] + v2[2*i+1];
        end
        for (i = 0; i < 16; i = i + 1) begin : red_16
            always @(posedge clk) if (state == 6) v2[i] <= v2[2*i] + v2[2*i+1];
        end
        for (i = 0; i < 8; i = i + 1) begin : red_8
            always @(posedge clk) if (state == 7) v2[i] <= v2[2*i] + v2[2*i+1];
        end
        for (i = 0; i < 4; i = i + 1) begin : red_4
            always @(posedge clk) if (state == 8) v2[i] <= v2[2*i] + v2[2*i+1];
        end
        for (i = 0; i < 2; i = i + 1) begin : red_2
            always @(posedge clk) if (state == 9) v2[i] <= v2[2*i] + v2[2*i+1];
        end
        for (i = 0; i < 1; i = i + 1) begin : red_1
            always @(posedge clk) if (state == 10) v2[i] <= v2[2*i] + v2[2*i+1];
        end
    endgenerate

endmodule