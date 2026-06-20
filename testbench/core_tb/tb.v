//`timescale 1ns / 1ps

//module tb_Computer;

//    reg clk;
//    reg reset;
//    reg [31:0] input_value;
//    reg input_value_valid;
    
//    wire waiting_for_input;
//    wire done;
    
//    Computer uut (
//        .clk(clk),
//        .reset(reset),
//        .input_value(input_value),
//        .input_value_valid(input_value_valid),
//        .waiting_for_input(waiting_for_input),
//        .done(done)
//    );

//    always #5 clk = ~clk;

//    integer cycle_count;

//    initial begin
//        clk = 0;
//        reset = 1;
//        input_value = 0;
//        input_value_valid = 0;
//        cycle_count = 0;
        
//        $display("\n==================================================");
//        $display("   STARTING MIPS PROCESSOR SIMULATION");
//        $display("==================================================\n");
        
//        // 0: lw $1, 16($0) -> Load word from byte address 16 (Word 4) into $1
//        uut.mem.mem[0] = 32'h8C010010; 
        
//        // 1: syscall $1, $2 (Execute SYS_read, requests input to $2)
//        uut.mem.mem[1] = 32'h0020100C; 
        
//        // 2: lw $1, 20($0) -> Load word from byte address 20 (Word 5) into $1
//        uut.mem.mem[2] = 32'h8C010014; 
        
//        // 3: syscall $1, $0 (Execute SYS_exit)
//        uut.mem.mem[3] = 32'h0020000C; 
        
//        // --- Pre-loaded Data in Memory ---
//        uut.mem.mem[4] = 32'd1003;  // Word 4 (Address 16) = SYS_read
//        uut.mem.mem[5] = 32'd10;    // Word 5 (Address 20) = SYS_exit

//        #20 reset = 0;
//        $display("[%0t ns] Reset de-asserted. Processor executing...", $time);

//        // --- Handle First Keyboard Input ---
//        while (waiting_for_input == 1'b0) @(posedge clk); 
//        #10;
//        input_value = 32'd42; // Injecting the value 42
//        input_value_valid = 1'b1;
//        $display("[%0t ns] ---> SYS_READ Triggered: Injecting Input = %0d", $time, input_value);
        
//        while (waiting_for_input == 1'b1) @(posedge clk); 
//        #10;
//        input_value_valid = 1'b0;
//        $display("[%0t ns]      Input accepted by processor.", $time);

//        // --- Wait for Program Exit ---
//        while (done == 1'b0) @(posedge clk); 
        
//        $display("\n[%0t ns] SYS_EXIT Triggered. Processor halted.", $time);
        
//        // --- Display Results ---
//        $display("\n==================================================");
//        $display("   FINAL SIMULATION RESULTS");
//        $display("==================================================");
//        $display("Total Active Cycles: %0d", cycle_count);
//        $display("--------------------------------------------------");
//        $display("Reg $1 (Syscall #): %0d", uut.proc.regfile[1]);
//        $display("Reg $2 (Input Val): %0d", uut.proc.regfile[2]);
//        $display("==================================================\n");
//        $finish;
//    end

//    always @(posedge clk) begin
//        if (!reset && !done) cycle_count = cycle_count + 1;
//    end

//endmodule




`timescale 1ns / 1ps

module tb_Computer;

    reg clk;
    reg reset;
    reg [31:0] input_value;
    reg input_value_valid;
    
    wire waiting_for_input;
    wire done;
    
    Computer uut (
        .clk(clk),
        .reset(reset),
        .input_value(input_value),
        .input_value_valid(input_value_valid),
        .waiting_for_input(waiting_for_input),
        .done(done)
    );

    always #5 clk = ~clk;

    integer cycle_count;

    initial begin
        clk = 0;
        reset = 1;
        input_value = 0;
        input_value_valid = 0;
        cycle_count = 0;
        
        $display("\n==================================================");
        $display("   STARTING MIPS Z=X+Y SIMULATION");
        $display("==================================================\n");
        
        // --- TRANSLATED MACHINE CODE ---
        // 0: addi $1, $0, 1003 (Load SYS_read)
        uut.mem.mem[0] = 32'h200103EB; 
        
        // 1: syscall $1, $2 (Execute SYS_read for 'x')
        uut.mem.mem[1] = 32'h0020100C; 
        
        // 2: syscall $1, $3 (Execute SYS_read for 'y')
        // Uses the same 1003 still in $1, requests input to $3
        uut.mem.mem[2] = 32'h0020180C; 
        
        // 3: add $4, $2, $3 (z = x + y)
        uut.mem.mem[3] = 32'h00432020;
        
        // 4: addi $1, $0, 1004 (Load SYS_print)
        uut.mem.mem[4] = 32'h200103EC;
        
        // 5: syscall $1, $4 (Execute SYS_print for 'z')
        uut.mem.mem[5] = 32'h0020200C;
        
        // 6: addi $1, $0, 1001 (Load SYS_exit)
        uut.mem.mem[6] = 32'h200103E9;
        
        // 7: syscall $1, $0 (Execute SYS_exit)
        uut.mem.mem[7] = 32'h0020000C; 

        #20 reset = 0;
        $display("[%0t ns] Reset de-asserted. Processor executing...", $time);

        // --- Handle Input 1 (x) ---
        while (waiting_for_input == 1'b0) @(posedge clk); 
        #10;
        input_value = 32'd150; // Let's set x = 150
        input_value_valid = 1'b1;
        $display("[%0t ns] ---> Handshake: Injecting x = %0d", $time, input_value);
        
        while (waiting_for_input == 1'b1) @(posedge clk); 
        #10;
        input_value_valid = 1'b0;

        // --- Handle Input 2 (y) ---
        while (waiting_for_input == 1'b0) @(posedge clk); 
        #10;
        input_value = 32'd250; // Let's set y = 250
        input_value_valid = 1'b1;
        $display("[%0t ns] ---> Handshake: Injecting y = %0d", $time, input_value);
        
        while (waiting_for_input == 1'b1) @(posedge clk); 
        #10;
        input_value_valid = 1'b0;

        // --- Wait for Program Exit ---
        while (done == 1'b0) @(posedge clk); 
        
        $display("\n[%0t ns] SYS_EXIT Triggered. Processor halted.", $time);
        $display("==================================================\n");
        $finish;
    end

    always @(posedge clk) begin
        if (!reset && !done) cycle_count = cycle_count + 1;
    end

endmodule