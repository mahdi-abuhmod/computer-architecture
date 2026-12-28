`timescale 1ns/1ps

module cpu(
    input clk,
    input reset,

    output [31:0] dbg_pc,
    output [31:0] dbg_if_inst,
    output [31:0] dbg_id_inst,
    output [31:0] dbg_ex_inst,
    output [31:0] dbg_mem_inst,
    output [31:0] dbg_wb_inst,
    output [31:0] dbg_alu_result,
    output [31:0] dbg_mem_out,
    output [31:0] dbg_wb_data,

    output dbg_ex_regwrite,
    output dbg_ex_memread,
    output dbg_ex_memwrite,
    output dbg_ex_memtoreg,
    output dbg_ex_branch,
    output dbg_ex_bne,
    output dbg_ex_jump,
    output dbg_ex_jal,
    output dbg_ex_jr,
    output dbg_ex_swap,

    output [1:0] dbg_forward_a,
    output [1:0] dbg_forward_b,
    output       dbg_stall,
    output       dbg_kill,
    output       dbg_pc_write,
    output       dbg_if_id_write
);
    localparam NOP = 32'h20000000; // CLR R0, safe NOP because writes to R0 are ignored

    // Opcodes used by the hazard unit and source-register logic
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

    // ============================================================
    // Program Counter and IF stage
    // ============================================================
    reg [31:0] pc;
    wire [31:0] if_instruction;

    instruction_memory imem(
        .addr(pc),
        .instruction(if_instruction)
    );

    // ============================================================
    // IF/ID pipeline register
    // ============================================================
    reg [31:0] if_id_inst;
    reg [31:0] if_id_pc;

    // ============================================================
    // ID stage decode
    // ============================================================
    wire [5:0]  id_opcode = if_id_inst[31:26];
    wire [3:0]  id_rd     = if_id_inst[25:22]; // R-type Rd
    wire [3:0]  id_rs     = if_id_inst[21:18]; // Rs in R/I type
    wire [3:0]  id_rt_r   = if_id_inst[17:14]; // R-type Rt
    wire [3:0]  id_rt_i   = if_id_inst[25:22]; // I-type Rt
    wire [17:0] id_imm18  = if_id_inst[17:0];
    wire [25:0] id_off26  = if_id_inst[25:0];

    wire id_is_rtype = (id_opcode <= OP_JR);
    wire [3:0] id_read_reg1 = id_rs;
    wire [3:0] id_read_reg2 = id_is_rtype ? id_rt_r : id_rt_i;

    // Source-use information for the load-use hazard detector.
    // Rs is used by ALU R-type, JR, immediate arithmetic/logical, memory, and branches.
    // Rt is used by ALU R-type, SW, SWAP, BEQ, and BNE.
    wire id_uses_rs = ((id_opcode >= OP_ADD)  && (id_opcode <= OP_SRL)) ||
                       (id_opcode == OP_JR) ||
                       ((id_opcode >= OP_ADDI) && (id_opcode <= OP_BNE));

    wire id_uses_rt = ((id_opcode >= OP_ADD)  && (id_opcode <= OP_SRL)) ||
                       (id_opcode == OP_SW)   ||
                       (id_opcode == OP_SWAP) ||
                       (id_opcode == OP_BEQ)  ||
                       (id_opcode == OP_BNE);

    wire id_reg_write;
    wire id_mem_read;
    wire id_mem_write;
    wire id_mem_to_reg;
    wire id_alu_src;
    wire id_reg_dst;
    wire id_branch;
    wire id_branch_ne;
    wire id_jump;
    wire id_jal;
    wire id_jr;
    wire id_swap;
    wire id_imm_zero_ext;
    wire [3:0] id_alu_control;

    control_unit cu(
        .opcode(id_opcode),
        .reg_write(id_reg_write),
        .mem_read(id_mem_read),
        .mem_write(id_mem_write),
        .mem_to_reg(id_mem_to_reg),
        .alu_src(id_alu_src),
        .reg_dst(id_reg_dst),
        .branch(id_branch),
        .branch_ne(id_branch_ne),
        .jump(id_jump),
        .jal(id_jal),
        .jr(id_jr),
        .swap(id_swap),
        .imm_zero_ext(id_imm_zero_ext),
        .alu_control(id_alu_control)
    );

    wire [31:0] reg_read_data1;
    wire [31:0] reg_read_data2;

    // WB stage wires are declared here because the register file writes in WB.
    wire [31:0] wb_write_data;
    wire [3:0]  wb_write_reg;
    wire        wb_reg_write;

    regfile rf(
        .clk(clk),
        .reset(reset),
        .read_reg1(id_read_reg1),
        .read_reg2(id_read_reg2),
        .write_reg(wb_write_reg),
        .write_data(wb_write_data),
        .reg_write(wb_reg_write),
        .read_data1(reg_read_data1),
        .read_data2(reg_read_data2)
    );

    wire [31:0] id_imm_ext = id_imm_zero_ext ? {14'b0, id_imm18} : {{14{id_imm18[17]}}, id_imm18};
    wire [31:0] id_j_ext   = {{6{id_off26[25]}}, id_off26};
    wire [3:0]  id_dest_reg = id_jal ? 4'd14 : (id_reg_dst ? id_rd : id_rt_i);

    // ============================================================
    // ID/EX pipeline register
    // ============================================================
    reg [31:0] id_ex_inst;
    reg [31:0] id_ex_pc;
    reg [31:0] id_ex_rs_data;
    reg [31:0] id_ex_rt_data;
    reg [31:0] id_ex_imm_ext;
    reg [31:0] id_ex_j_ext;
    reg [3:0]  id_ex_rs_reg;
    reg [3:0]  id_ex_rt_reg;
    reg [3:0]  id_ex_dest_reg;

    reg        id_ex_reg_write;
    reg        id_ex_mem_read;
    reg        id_ex_mem_write;
    reg        id_ex_mem_to_reg;
    reg        id_ex_alu_src;
    reg        id_ex_branch;
    reg        id_ex_branch_ne;
    reg        id_ex_jump;
    reg        id_ex_jal;
    reg        id_ex_jr;
    reg        id_ex_swap;
    reg [3:0]  id_ex_alu_control;

    // ============================================================
    // Hazard Detection Unit: load-use stall
    // ============================================================
    wire load_use_stall = id_ex_mem_read && id_ex_reg_write && (id_ex_dest_reg != 4'd0) &&
                         ((id_uses_rs && (id_ex_dest_reg == id_read_reg1)) ||
                          (id_uses_rt && (id_ex_dest_reg == id_read_reg2)));

    // ============================================================
    // EX/MEM pipeline register
    // ============================================================
    reg [31:0] ex_mem_inst;
    reg [31:0] ex_mem_alu_result;
    reg [31:0] ex_mem_rt_data;
    reg [31:0] ex_mem_link_addr;
    reg [3:0]  ex_mem_dest_reg;

    reg        ex_mem_reg_write;
    reg        ex_mem_mem_read;
    reg        ex_mem_mem_write;
    reg        ex_mem_mem_to_reg;
    reg        ex_mem_jal;
    reg        ex_mem_swap;

    // ============================================================
    // MEM stage
    // ============================================================
    wire [31:0] data_mem_read;

    data_memory dmem(
        .clk(clk),
        .mem_read(ex_mem_mem_read),
        .mem_write(ex_mem_mem_write),
        .addr(ex_mem_alu_result),
        .write_data(ex_mem_rt_data),
        .read_data(data_mem_read)
    );

    // ============================================================
    // MEM/WB pipeline register
    // ============================================================
    reg [31:0] mem_wb_inst;
    reg [31:0] mem_wb_alu_result;
    reg [31:0] mem_wb_mem_data;
    reg [31:0] mem_wb_link_addr;
    reg [3:0]  mem_wb_dest_reg;

    reg        mem_wb_reg_write;
    reg        mem_wb_mem_to_reg;
    reg        mem_wb_jal;
    reg        mem_wb_swap;

    // ============================================================
    // WB stage
    // ============================================================
    assign wb_write_data = mem_wb_jal ? mem_wb_link_addr :
                           (mem_wb_mem_to_reg ? mem_wb_mem_data : mem_wb_alu_result);
    assign wb_write_reg  = mem_wb_dest_reg;
    assign wb_reg_write  = mem_wb_reg_write;

    // ============================================================
    // Forwarding Unit
    //   00 = original ID/EX value
    //   10 = forward from EX/MEM
    //   01 = forward from MEM/WB
    // ============================================================
    wire ex_mem_can_forward = ex_mem_reg_write && !ex_mem_mem_to_reg && (ex_mem_dest_reg != 4'd0);
    wire mem_wb_can_forward = mem_wb_reg_write && (mem_wb_dest_reg != 4'd0);

    wire [31:0] ex_mem_forward_data = ex_mem_jal ? ex_mem_link_addr : ex_mem_alu_result;
    wire [31:0] mem_wb_forward_data = wb_write_data;

    wire [1:0] forward_a = (ex_mem_can_forward && (ex_mem_dest_reg == id_ex_rs_reg)) ? 2'b10 :
                           (mem_wb_can_forward && (mem_wb_dest_reg == id_ex_rs_reg)) ? 2'b01 :
                           2'b00;

    wire [1:0] forward_b = (ex_mem_can_forward && (ex_mem_dest_reg == id_ex_rt_reg)) ? 2'b10 :
                           (mem_wb_can_forward && (mem_wb_dest_reg == id_ex_rt_reg)) ? 2'b01 :
                           2'b00;

    wire [31:0] forward_a_data = (forward_a == 2'b10) ? ex_mem_forward_data :
                                 (forward_a == 2'b01) ? mem_wb_forward_data :
                                 id_ex_rs_data;

    wire [31:0] forward_b_data = (forward_b == 2'b10) ? ex_mem_forward_data :
                                 (forward_b == 2'b01) ? mem_wb_forward_data :
                                 id_ex_rt_data;

    // ============================================================
    // EX stage
    // ============================================================
    wire [31:0] ex_alu_b = id_ex_alu_src ? id_ex_imm_ext : forward_b_data;
    wire [31:0] ex_alu_result;
    wire        ex_alu_zero;

    alu alu0(
        .a(forward_a_data),
        .b(ex_alu_b),
        .alu_control(id_ex_alu_control),
        .result(ex_alu_result),
        .zero(ex_alu_zero)
    );

    wire ex_equal = (forward_a_data == forward_b_data);
    wire ex_branch_taken = id_ex_branch && ((id_ex_branch_ne && !ex_equal) || (!id_ex_branch_ne && ex_equal));
    wire ex_take_control = ex_branch_taken || id_ex_jump || id_ex_jr;

    wire [31:0] ex_branch_target = id_ex_pc + id_ex_imm_ext;
    wire [31:0] ex_jump_target   = id_ex_pc + id_ex_j_ext;
    wire [31:0] ex_jr_target     = forward_a_data;
    wire [31:0] ex_control_target = id_ex_jr ? ex_jr_target :
                                    (id_ex_jump ? ex_jump_target : ex_branch_target);

    wire [31:0] pc_plus_one = pc + 32'd1;

    // ============================================================
    // Pipeline register update
    // ============================================================
    always @(posedge clk or posedge reset) begin
        if (reset) begin
            pc <= 32'b0;

            if_id_inst <= NOP;
            if_id_pc   <= 32'b0;

            id_ex_inst <= NOP;
            id_ex_pc <= 32'b0;
            id_ex_rs_data <= 32'b0;
            id_ex_rt_data <= 32'b0;
            id_ex_imm_ext <= 32'b0;
            id_ex_j_ext <= 32'b0;
            id_ex_rs_reg <= 4'b0;
            id_ex_rt_reg <= 4'b0;
            id_ex_dest_reg <= 4'b0;
            id_ex_reg_write <= 1'b0;
            id_ex_mem_read <= 1'b0;
            id_ex_mem_write <= 1'b0;
            id_ex_mem_to_reg <= 1'b0;
            id_ex_alu_src <= 1'b0;
            id_ex_branch <= 1'b0;
            id_ex_branch_ne <= 1'b0;
            id_ex_jump <= 1'b0;
            id_ex_jal <= 1'b0;
            id_ex_jr <= 1'b0;
            id_ex_swap <= 1'b0;
            id_ex_alu_control <= 4'b0;

            ex_mem_inst <= NOP;
            ex_mem_alu_result <= 32'b0;
            ex_mem_rt_data <= 32'b0;
            ex_mem_link_addr <= 32'b0;
            ex_mem_dest_reg <= 4'b0;
            ex_mem_reg_write <= 1'b0;
            ex_mem_mem_read <= 1'b0;
            ex_mem_mem_write <= 1'b0;
            ex_mem_mem_to_reg <= 1'b0;
            ex_mem_jal <= 1'b0;
            ex_mem_swap <= 1'b0;

            mem_wb_inst <= NOP;
            mem_wb_alu_result <= 32'b0;
            mem_wb_mem_data <= 32'b0;
            mem_wb_link_addr <= 32'b0;
            mem_wb_dest_reg <= 4'b0;
            mem_wb_reg_write <= 1'b0;
            mem_wb_mem_to_reg <= 1'b0;
            mem_wb_jal <= 1'b0;
            mem_wb_swap <= 1'b0;
        end else begin
            // PC update. Control transfer has priority over a stall.
            if (ex_take_control)
                pc <= ex_control_target;
            else if (!load_use_stall)
                pc <= pc_plus_one;
            else
                pc <= pc;

            // IF/ID register: kill on control transfer, hold on stall, otherwise load fetched instruction.
            if (ex_take_control) begin
                if_id_inst <= NOP;
                if_id_pc   <= 32'b0;
            end else if (load_use_stall) begin
                if_id_inst <= if_id_inst;
                if_id_pc   <= if_id_pc;
            end else begin
                if_id_inst <= if_instruction;
                if_id_pc   <= pc;
            end

            // ID/EX register: insert a bubble on kill or load-use stall.
            if (ex_take_control || load_use_stall) begin
                id_ex_inst <= NOP;
                id_ex_pc <= 32'b0;
                id_ex_rs_data <= 32'b0;
                id_ex_rt_data <= 32'b0;
                id_ex_imm_ext <= 32'b0;
                id_ex_j_ext <= 32'b0;
                id_ex_rs_reg <= 4'b0;
                id_ex_rt_reg <= 4'b0;
                id_ex_dest_reg <= 4'b0;
                id_ex_reg_write <= 1'b0;
                id_ex_mem_read <= 1'b0;
                id_ex_mem_write <= 1'b0;
                id_ex_mem_to_reg <= 1'b0;
                id_ex_alu_src <= 1'b0;
                id_ex_branch <= 1'b0;
                id_ex_branch_ne <= 1'b0;
                id_ex_jump <= 1'b0;
                id_ex_jal <= 1'b0;
                id_ex_jr <= 1'b0;
                id_ex_swap <= 1'b0;
                id_ex_alu_control <= 4'b0;
            end else begin
                id_ex_inst <= if_id_inst;
                id_ex_pc <= if_id_pc;
                id_ex_rs_data <= reg_read_data1;
                id_ex_rt_data <= reg_read_data2;
                id_ex_imm_ext <= id_imm_ext;
                id_ex_j_ext <= id_j_ext;
                id_ex_rs_reg <= id_read_reg1;
                id_ex_rt_reg <= id_read_reg2;
                id_ex_dest_reg <= id_dest_reg;
                id_ex_reg_write <= id_reg_write;
                id_ex_mem_read <= id_mem_read;
                id_ex_mem_write <= id_mem_write;
                id_ex_mem_to_reg <= id_mem_to_reg;
                id_ex_alu_src <= id_alu_src;
                id_ex_branch <= id_branch;
                id_ex_branch_ne <= id_branch_ne;
                id_ex_jump <= id_jump;
                id_ex_jal <= id_jal;
                id_ex_jr <= id_jr;
                id_ex_swap <= id_swap;
                id_ex_alu_control <= id_alu_control;
            end

            // EX/MEM register. Store/SWAP write data uses ForwardB output.
            ex_mem_inst <= id_ex_inst;
            ex_mem_alu_result <= ex_alu_result;
            ex_mem_rt_data <= forward_b_data;
            ex_mem_link_addr <= id_ex_pc + 32'd1;
            ex_mem_dest_reg <= id_ex_dest_reg;
            ex_mem_reg_write <= id_ex_reg_write;
            ex_mem_mem_read <= id_ex_mem_read;
            ex_mem_mem_write <= id_ex_mem_write;
            ex_mem_mem_to_reg <= id_ex_mem_to_reg;
            ex_mem_jal <= id_ex_jal;
            ex_mem_swap <= id_ex_swap;

            // MEM/WB register
            mem_wb_inst <= ex_mem_inst;
            mem_wb_alu_result <= ex_mem_alu_result;
            mem_wb_mem_data <= data_mem_read;
            mem_wb_link_addr <= ex_mem_link_addr;
            mem_wb_dest_reg <= ex_mem_dest_reg;
            mem_wb_reg_write <= ex_mem_reg_write;
            mem_wb_mem_to_reg <= ex_mem_mem_to_reg;
            mem_wb_jal <= ex_mem_jal;
            mem_wb_swap <= ex_mem_swap;
        end
    end

    // ============================================================
    // Debug outputs for waveform
    // ============================================================
    assign dbg_pc = pc;
    assign dbg_if_inst = if_instruction;
    assign dbg_id_inst = if_id_inst;
    assign dbg_ex_inst = id_ex_inst;
    assign dbg_mem_inst = ex_mem_inst;
    assign dbg_wb_inst = mem_wb_inst;
    assign dbg_alu_result = ex_alu_result;
    assign dbg_mem_out = data_mem_read;
    assign dbg_wb_data = wb_write_data;

    assign dbg_ex_regwrite = id_ex_reg_write;
    assign dbg_ex_memread  = id_ex_mem_read;
    assign dbg_ex_memwrite = id_ex_mem_write;
    assign dbg_ex_memtoreg = id_ex_mem_to_reg;
    assign dbg_ex_branch   = id_ex_branch;
    assign dbg_ex_bne      = id_ex_branch_ne;
    assign dbg_ex_jump     = id_ex_jump;
    assign dbg_ex_jal      = id_ex_jal;
    assign dbg_ex_jr       = id_ex_jr;
    assign dbg_ex_swap     = id_ex_swap;

    assign dbg_forward_a = forward_a;
    assign dbg_forward_b = forward_b;
    assign dbg_stall = load_use_stall;
    assign dbg_kill = ex_take_control;
    assign dbg_pc_write = ex_take_control || !load_use_stall;
    assign dbg_if_id_write = !load_use_stall && !ex_take_control;
endmodule
