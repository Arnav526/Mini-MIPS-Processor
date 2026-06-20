// ============================================================
// CS220 Lab#10 - Assignment#2 Testbench
// Tests mat_vec_mul:
//   1. Loads 16x16 matrix M and 16x1 vector x
//   2. Waits for done
//   3. Computes expected y = M*x in simulation
//   4. Reads y[i] via index port and compares each element
// ============================================================
`timescale 1ns/1ps

module tb_mat_vec_mul;

    // --------------------------------------------------------
    // DUT ports
    // --------------------------------------------------------
    reg        clk;
    reg [3:0]  row_id;
    reg [3:0]  col_id;
    reg [31:0] value;
    reg        vector_id;
    reg        input_done;
    reg [3:0]  index;
    reg        start_arm;
    reg        stop_arm;

    wire [31:0] y_out;
    wire        done;
    wire [31:0] arm_cycles;

    // --------------------------------------------------------
    // DUT
    // --------------------------------------------------------
    mat_vec_mul dut (
        .clk        (clk),
        .row_id     (row_id),
        .col_id     (col_id),
        .value      (value),
        .vector_id  (vector_id),
        .input_done (input_done),
        .index      (index),
        .start_arm  (start_arm),
        .stop_arm   (stop_arm),
        .y_out      (y_out),
        .done       (done),
        .arm_cycles (arm_cycles)
    );

    // --------------------------------------------------------
    // Clock
    // --------------------------------------------------------
    initial clk = 0;
    always #5 clk = ~clk;

    // --------------------------------------------------------
    // Reference data
    // --------------------------------------------------------
    integer i, k;
    reg signed [31:0] M_ref [0:15][0:15];
    reg signed [31:0] x_ref [0:15];
    reg signed [31:0] y_ref [0:15];
    reg signed [31:0] y_fpga[0:15];
    integer pass_count, fail_count;

    // --------------------------------------------------------
    // Main test
    // --------------------------------------------------------
    initial begin
        $dumpfile("tb_mat_vec_mul.vcd");
        $dumpvars(0, tb_mat_vec_mul);

        // Init
        row_id     = 0;  col_id    = 0;
        value      = 0;  vector_id = 0;
        input_done = 0;  index     = 0;
        start_arm  = 0;  stop_arm  = 0;
        pass_count = 0;  fail_count = 0;

        // --------------------------------------------------
        // Build reference data
        //   M[i][k] = (i*16 + k) % 10 - 5
        //   x[i]    = i - 7
        // --------------------------------------------------
        for (i = 0; i < 16; i = i + 1) begin
            x_ref[i] = i - 7;
            for (k = 0; k < 16; k = k + 1)
                M_ref[i][k] = (i*16 + k) % 10 - 5;
        end

        // Compute reference y
        for (i = 0; i < 16; i = i + 1) begin
            y_ref[i] = 0;
            for (k = 0; k < 16; k = k + 1)
                y_ref[i] = y_ref[i] + M_ref[i][k] * x_ref[k];
        end

        // --------------------------------------------------
        // Step 1: Load matrix M (vector_id=0)
        // --------------------------------------------------
        @(posedge clk); #1;
        vector_id = 1'b0;
        for (i = 0; i < 16; i = i + 1) begin
            for (k = 0; k < 16; k = k + 1) begin
                row_id = i[3:0];
                col_id = k[3:0];
                value  = M_ref[i][k];
                @(posedge clk); #1;
            end
        end

        // --------------------------------------------------
        // Step 2: Load vector x (vector_id=1)
        // --------------------------------------------------
        vector_id = 1'b1;
        for (i = 0; i < 16; i = i + 1) begin
            row_id = i[3:0];
            value  = x_ref[i];
            @(posedge clk); #1;
        end

        // Signal done
        input_done = 1'b1;
        @(posedge clk); #1;

        // --------------------------------------------------
        // Step 3: Wait for FPGA computation (16 rows * 7 cycles = 112)
        // --------------------------------------------------
        $display("Waiting for FPGA matrix-vector multiply to complete...");
        wait (done === 1'b1);
        @(posedge clk); #1;
        $display("FPGA done!");

        // --------------------------------------------------
        // Step 4: Read each y[i] by asserting index
        // --------------------------------------------------
        $display("\n--- Comparing FPGA y vs Reference y ---");
        for (i = 0; i < 16; i = i + 1) begin
            index = i[3:0];
            #1;   // combinational read; small delay
            y_fpga[i] = $signed(y_out);
            if ($signed(y_out) === y_ref[i]) begin
                $display("y[%2d]: FPGA=%6d  REF=%6d  PASS", i, $signed(y_out), y_ref[i]);
                pass_count = pass_count + 1;
            end else begin
                $display("y[%2d]: FPGA=%6d  REF=%6d  FAIL ***", i, $signed(y_out), y_ref[i]);
                fail_count = fail_count + 1;
            end
        end

        $display("\n--- Summary: %0d PASS, %0d FAIL ---", pass_count, fail_count);

        // --------------------------------------------------
        // Step 5: Simulate ARM timing
        //   ARM does 16*(16 muls + 15 adds) = 16*31 = 496 operations
        //   We simulate ~200 cycles of ARM work
        // --------------------------------------------------
        $display("\nSimulating ARM timing...");
        start_arm = 1'b1;
        // Simulate ARM nested loops
        for (i = 0; i < 16; i = i + 1) begin
            for (k = 0; k < 16; k = k + 1) begin
                @(posedge clk); #1;  // one cycle per multiply-add
            end
        end
        stop_arm = 1'b1;
        @(posedge clk); #1;

        $display("ARM cycles measured: %0d", arm_cycles);
        // FPGA takes 112 cycles (7 per row * 16 rows)
        $display("Estimated speedup  : ~%0d (arm_cycles / 112)", arm_cycles / 112);

        #20;
        $display("\n=== Testbench complete ===");
        $finish;
    end

    // Timeout
    initial begin
        #500000;
        $display("TIMEOUT");
        $finish;
    end

endmodule
