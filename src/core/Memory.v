// memory.v
// CS220 Lab#9 - Memory Module
// 1024-byte (256-word) memory, big-endian
// Single read port (shared: instruction fetch & data load)
// Single write port (shared: instruction store & data store)

`include "defs.vh"

module Memory (
    input         clk,
    // Instruction / data address (word address, 8-bit)
    input  [7:0]  addr,
    // Write port
    input         write_enable,
    input  [31:0] write_data,
    // Memory command for data operations
    input  [1:0]  mem_command,
    // Read output
    output reg [31:0] read_data
);

    // 256 words x 32 bits
    reg [31:0] mem [0:255];

    // Synchronous write, asynchronous read
    always @(posedge clk) begin
        if (write_enable) begin
            mem[addr] <= write_data;
        end
    end

    always @(*) begin
        read_data = mem[addr];
    end

endmodule
