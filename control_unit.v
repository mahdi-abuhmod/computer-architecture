`timescale 1ns/1ps

module control_unit(
    input  [5:0] opcode,
    output reg       reg_write,
    output reg       mem_read,
    output reg       mem_write,
    output reg       mem_to_reg,
    output reg       alu_src,
    output reg       reg_dst,
    output reg       branch,
    output reg       branch_ne,
    output reg       jump,
    output reg       jal,
    output reg       jr,
    output reg       swap,
    output reg       imm_zero_ext,
    output reg [3:0] alu_control
);
    // Opcodes
    localparam OP_ADD  = 6'd0;
    localparam OP_SUB  = 6'd1;
    localparam OP_AND  = 6'd2;
    localparam OP_OR   = 6'd3;
    localparam OP_XOR  = 6'd4;
    localparam OP_NOR  = 6'd5;
    localparam OP_SLL  = 6'd6;
    localparam OP_SRL  = 6'd7;
    localparam OP_CLR  = 6'd8;
    localparam OP_JR   = 6'd9;
    localparam OP_ADDI = 6'd10;
    localparam OP_ANDI = 6'd11;
    localparam OP_ORI  = 6'd12;
    localparam OP_LW   = 6'd13;
    localparam OP_SW   = 6'd14;
    localparam OP_SWAP = 6'd15;
    localparam OP_BEQ  = 6'd16;
    localparam OP_BNE  = 6'd17;
    localparam OP_J    = 6'd18;
    localparam OP_JAL  = 6'd19;

    // ALU control values
    localparam ALU_ADD = 4'd0;
    localparam ALU_SUB = 4'd1;
    localparam ALU_AND = 4'd2;
    localparam ALU_OR  = 4'd3;
    localparam ALU_XOR = 4'd4;
    localparam ALU_NOR = 4'd5;
    localparam ALU_SLL = 4'd6;
    localparam ALU_SRL = 4'd7;
    localparam ALU_CLR = 4'd8;

    always @(*) begin
        reg_write    = 1'b0;
        mem_read     = 1'b0;
        mem_write    = 1'b0;
        mem_to_reg   = 1'b0;
        alu_src      = 1'b0;
        reg_dst      = 1'b0;
        branch       = 1'b0;
        branch_ne    = 1'b0;
        jump         = 1'b0;
        jal          = 1'b0;
        jr           = 1'b0;
        swap         = 1'b0;
        imm_zero_ext = 1'b0;
        alu_control  = ALU_ADD;

        case (opcode)
            OP_ADD: begin reg_write = 1'b1; reg_dst = 1'b1; alu_control = ALU_ADD; end
            OP_SUB: begin reg_write = 1'b1; reg_dst = 1'b1; alu_control = ALU_SUB; end
            OP_AND: begin reg_write = 1'b1; reg_dst = 1'b1; alu_control = ALU_AND; end
            OP_OR : begin reg_write = 1'b1; reg_dst = 1'b1; alu_control = ALU_OR;  end
            OP_XOR: begin reg_write = 1'b1; reg_dst = 1'b1; alu_control = ALU_XOR; end
            OP_NOR: begin reg_write = 1'b1; reg_dst = 1'b1; alu_control = ALU_NOR; end
            OP_SLL: begin reg_write = 1'b1; reg_dst = 1'b1; alu_control = ALU_SLL; end
            OP_SRL: begin reg_write = 1'b1; reg_dst = 1'b1; alu_control = ALU_SRL; end
            OP_CLR: begin reg_write = 1'b1; reg_dst = 1'b1; alu_control = ALU_CLR; end
            OP_JR : begin jr = 1'b1; end

            OP_ADDI: begin reg_write = 1'b1; alu_src = 1'b1; alu_control = ALU_ADD; end
            OP_ANDI: begin reg_write = 1'b1; alu_src = 1'b1; imm_zero_ext = 1'b1; alu_control = ALU_AND; end
            OP_ORI : begin reg_write = 1'b1; alu_src = 1'b1; imm_zero_ext = 1'b1; alu_control = ALU_OR;  end
            OP_LW  : begin reg_write = 1'b1; mem_read = 1'b1; mem_to_reg = 1'b1; alu_src = 1'b1; alu_control = ALU_ADD; end
            OP_SW  : begin mem_write = 1'b1; alu_src = 1'b1; alu_control = ALU_ADD; end
            OP_SWAP: begin reg_write = 1'b1; mem_read = 1'b1; mem_write = 1'b1; mem_to_reg = 1'b1; alu_src = 1'b1; swap = 1'b1; alu_control = ALU_ADD; end
            OP_BEQ : begin branch = 1'b1; branch_ne = 1'b0; alu_control = ALU_SUB; end
            OP_BNE : begin branch = 1'b1; branch_ne = 1'b1; alu_control = ALU_SUB; end

            OP_J   : begin jump = 1'b1; end
            OP_JAL : begin jump = 1'b1; jal = 1'b1; reg_write = 1'b1; end
            default: begin end
        endcase
    end
endmodule
