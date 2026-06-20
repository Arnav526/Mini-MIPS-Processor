`timescale 1ns / 1ps

module tb_vec_add_reduce();
    reg clk;
    reg [8:0] index;
    reg [31:0] value;
    reg vector_id, input_done, start_arm, stop_arm;
    wire [31:0] reduction_result;
    wire done;
    wire [31:0] arm_cycles;

    vec_add_reduce uut (
        .clk(clk), .index(index), .value(value), .vector_id(vector_id),
        .input_done(input_done), .start_arm(start_arm), .stop_arm(stop_arm),
        .reduction_result(reduction_result), .done(done), .arm_cycles(arm_cycles)
    );

    always #5 clk = ~clk;

    integer i;
    initial begin
        clk = 0; index = 0; value = 0; vector_id = 0; 
        input_done = 0; start_arm = 0; stop_arm = 0;
        #10;

        // Load Vector 0 with '1's
        for (i = 0; i < 512; i = i + 1) begin
            vector_id = 0; index = i; value = 1;
            #10;
        end

        // Load Vector 1 with '2's
        for (i = 0; i < 512; i = i + 1) begin
            vector_id = 1; index = i; value = 2;
            #10;
        end

        // Trigger Computation
        input_done = 1; #10; input_done = 0;

        // Wait for FPGA completion
        wait(done == 1);
        $display("FPGA Reduction Result: %d (Expected: 1536)", reduction_result);

        // Simulate ARM execution delay
        start_arm = 1; #500; stop_arm = 1; #20;

        $display("ARM Cycles Tracked: %d", arm_cycles);
        $finish;
    end
endmodule