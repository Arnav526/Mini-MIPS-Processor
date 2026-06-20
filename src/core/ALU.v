// alu.v
// CS220 Lab#9 - ALU Module
// Supports: arithmetic, logical, shifts, lui, branch offset, load/store address

`include "defs.vh"

module ALU (
    input  [5:0]  opcode,
    input  [5:0]  funct,
    input  [31:0] A,           // regfile[rs]
    input  [31:0] B,           // regfile[rt]
    input  [4:0]  shamt,
    input  [31:0] branch_offset, // sign-extended immediate (also used for load/store)
    output reg [31:0] dest,
    output reg        dest_valid,
    output reg        branch_taken,
    output reg [31:0] branch_target
);

    always @(*) begin
        dest         = 32'd0;
        dest_valid   = 1'b0;
        branch_taken = 1'b0;
        branch_target= 32'd0;

        case (opcode)
            `OP_RTYPE: begin
                dest_valid = 1'b1;
                case (funct)
                    `FUNC_ADD,
                    `FUNC_ADDU: dest = A + B;
                    `FUNC_SUB:  dest = A - B;
                    `FUNC_AND:  dest = A & B;
                    `FUNC_OR:   dest = A | B;
                    `FUNC_NOR:  dest = ~(A | B);
                    `FUNC_SLT:  dest = ($signed(A) < $signed(B)) ? 32'd1 : 32'd0;
                    `FUNC_SLTU: dest = (A < B) ? 32'd1 : 32'd0;
                    `FUNC_SLL:  dest = B << shamt;
                    `FUNC_SRL:  dest = B >> shamt;
                    `FUNC_SRA:  dest = $signed(B) >>> shamt;
                    `FUNC_JR: begin
                        dest_valid   = 1'b0;
                        branch_taken = 1'b1;
                        branch_target= A;
                    end
                    `FUNC_JALR: begin
                        dest_valid   = 1'b1;
                        dest         = 32'd0; // PC+4 set by Processor
                        branch_taken = 1'b1;
                        branch_target= A;
                    end
                    default: dest = 32'd0;
                endcase
            end

            `OP_ADDI:  begin dest = A + branch_offset; dest_valid = 1'b1; end
            `OP_ANDI:  begin dest = A & branch_offset; dest_valid = 1'b1; end
            `OP_ORI:   begin dest = A | branch_offset; dest_valid = 1'b1; end
            `OP_SLTI:  begin dest = ($signed(A) < $signed(branch_offset)) ? 32'd1 : 32'd0; dest_valid = 1'b1; end

            // LUI: load upper immediate
            `OP_LUI: begin
                dest       = {branch_offset[15:0], 16'b0};
                dest_valid = 1'b1;
            end

            // BEQ / BNE
            `OP_BEQ: begin
                branch_taken  = (A == B);
                branch_target = branch_offset;
                dest_valid    = 1'b0;
            end
            `OP_BNE: begin
                branch_taken  = (A != B);
                branch_target = branch_offset;
                dest_valid    = 1'b0;
            end

            // Load instructions – compute byte address; dest_valid=1 (will write to regfile)
            `OP_LB,
            `OP_LBU,
            `OP_LH,
            `OP_LHU,
            `OP_LW: begin
                dest       = A + branch_offset; // byte address
                dest_valid = 1'b1;
            end

            // Store instructions – compute byte address; dest_valid=0 (no regfile write)
            `OP_SB,
            `OP_SH,
            `OP_SW: begin
                dest       = A + branch_offset; // byte address
                dest_valid = 1'b0;
            end

            default: begin
                dest       = 32'd0;
                dest_valid = 1'b0;
            end
        endcase
    end

endmodule
