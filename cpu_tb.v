`timescale 1ns/1ps

module cpu_tb;
    reg clk;
    reg reset;

    wire [31:0] dbg_pc;
    wire [31:0] dbg_if_inst;
    wire [31:0] dbg_id_inst;
    wire [31:0] dbg_ex_inst;
    wire [31:0] dbg_mem_inst;
    wire [31:0] dbg_wb_inst;
    wire [31:0] dbg_alu_result;
    wire [31:0] dbg_mem_out;
    wire [31:0] dbg_wb_data;

    wire dbg_ex_regwrite;
    wire dbg_ex_memread;
    wire dbg_ex_memwrite;
    wire dbg_ex_memtoreg;
    wire dbg_ex_branch;
    wire dbg_ex_bne;
    wire dbg_ex_jump;
    wire dbg_ex_jal;
    wire dbg_ex_jr;
    wire dbg_ex_swap;

    wire [1:0] dbg_forward_a;
    wire [1:0] dbg_forward_b;
    wire       dbg_stall;
    wire       dbg_kill;
    wire       dbg_pc_write;
    wire       dbg_if_id_write;

    integer pass_count;
    integer fail_count;
    integer forward_count;
    integer forward_exmem_count;
    integer forward_memwb_count;
    integer stall_count;
    integer kill_count;

    cpu uut(
        .clk(clk),
        .reset(reset),
        .dbg_pc(dbg_pc),
        .dbg_if_inst(dbg_if_inst),
        .dbg_id_inst(dbg_id_inst),
        .dbg_ex_inst(dbg_ex_inst),
        .dbg_mem_inst(dbg_mem_inst),
        .dbg_wb_inst(dbg_wb_inst),
        .dbg_alu_result(dbg_alu_result),
        .dbg_mem_out(dbg_mem_out),
        .dbg_wb_data(dbg_wb_data),
        .dbg_ex_regwrite(dbg_ex_regwrite),
        .dbg_ex_memread(dbg_ex_memread),
        .dbg_ex_memwrite(dbg_ex_memwrite),
        .dbg_ex_memtoreg(dbg_ex_memtoreg),
        .dbg_ex_branch(dbg_ex_branch),
        .dbg_ex_bne(dbg_ex_bne),
        .dbg_ex_jump(dbg_ex_jump),
        .dbg_ex_jal(dbg_ex_jal),
        .dbg_ex_jr(dbg_ex_jr),
        .dbg_ex_swap(dbg_ex_swap),
        .dbg_forward_a(dbg_forward_a),
        .dbg_forward_b(dbg_forward_b),
        .dbg_stall(dbg_stall),
        .dbg_kill(dbg_kill),
        .dbg_pc_write(dbg_pc_write),
        .dbg_if_id_write(dbg_if_id_write)
    );

    always #5 clk = ~clk;

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            forward_count <= 0;
            forward_exmem_count <= 0;
            forward_memwb_count <= 0;
            stall_count <= 0;
            kill_count <= 0;
        end else begin
            if ((dbg_forward_a != 2'b00) || (dbg_forward_b != 2'b00))
                forward_count <= forward_count + 1;
            if ((dbg_forward_a == 2'b10) || (dbg_forward_b == 2'b10))
                forward_exmem_count <= forward_exmem_count + 1;
            if ((dbg_forward_a == 2'b01) || (dbg_forward_b == 2'b01))
                forward_memwb_count <= forward_memwb_count + 1;
            if (dbg_stall)
                stall_count <= stall_count + 1;
            if (dbg_kill)
                kill_count <= kill_count + 1;
        end
    end

    task check_value;
        input [255:0] label;
        input [31:0] actual;
        input [31:0] expected;
        begin
            if (actual === expected) begin
                $display("PASS | %-34s | expected=%h actual=%h", label, expected, actual);
                pass_count = pass_count + 1;
            end else begin
                $display("FAIL | %-34s | expected=%h actual=%h", label, expected, actual);
                fail_count = fail_count + 1;
            end
        end
    endtask

    task check_nonzero;
        input [255:0] label;
        input integer actual;
        begin
            if (actual > 0) begin
                $display("PASS | %-34s | count=%0d", label, actual);
                pass_count = pass_count + 1;
            end else begin
                $display("FAIL | %-34s | count=%0d", label, actual);
                fail_count = fail_count + 1;
            end
        end
    endtask

    initial begin
        clk = 1'b0;
        reset = 1'b1;
        pass_count = 0;
        fail_count = 0;
        forward_count = 0;
        forward_exmem_count = 0;
        forward_memwb_count = 0;
        stall_count = 0;
        kill_count = 0;

        $dumpfile("cpu_wave.vcd");
        $dumpvars(0, cpu_tb);

        $display("============================================================");
        $display("ENCS4370 Project 2 - 32-bit RISC CPU Bonus Simulation");
        $display("Implementation: 5-stage pipeline with forwarding, stall, and kill/flush");
        $display("============================================================");

        #20;
        reset = 1'b0;

        // The bonus program has 40 real instructions and no manually inserted NOPs
        // between dependent instructions. Extra NOPs are only padding after the program.
        repeat (120) @(posedge clk);
        #1;

        $display("\n================ FINAL REGISTER CHECKS ================");
        check_value("R0 hardwired zero",        uut.rf.regs[0],  32'h00000000);
        check_value("SWAP result R1",           uut.rf.regs[1],  32'h00000064);
        check_value("SWAP-use forwarding R2",   uut.rf.regs[2],  32'h00000073);
        check_value("ADD result R3",            uut.rf.regs[3],  32'h0000000F);
        check_value("SUB/branch/forward safe R4", uut.rf.regs[4], 32'h0000000A);
        check_value("AND/branch safe R5",       uut.rf.regs[5],  32'h00000000);
        check_value("OR/jump safe R6",          uut.rf.regs[6],  32'h0000000F);
        check_value("XOR/jump safe R7",         uut.rf.regs[7],  32'h0000000F);
        check_value("NOR result R8",            uut.rf.regs[8],  32'hFFFFFFF0);
        check_value("ADDI shift amount R9",     uut.rf.regs[9],  32'h00000001);
        check_value("SLL + JR return R10",      uut.rf.regs[10], 32'h0000000B);
        check_value("SRL result R11",           uut.rf.regs[11], 32'h00000005);
        check_value("LW-use stall result R12",  uut.rf.regs[12], 32'h0000001E);
        check_value("LW result R13",            uut.rf.regs[13], 32'h0000000F);
        check_value("JAL link R14",             uut.rf.regs[14], 32'h00000022);
        check_value("Subroutine R15",           uut.rf.regs[15], 32'h000000DE);

        $display("\n================ FINAL MEMORY CHECKS ===================");
        check_value("SW Mem[0]",                uut.dmem.mem[0], 32'h0000000F);
        check_value("SWAP Mem[1]",              uut.dmem.mem[1], 32'h00000005);
        check_value("ANDI/ORI Mem[2]",          uut.dmem.mem[2], 32'h0003FFFB);
        check_value("CLR evidence Mem[3]",      uut.dmem.mem[3], 32'h00000000);

        $display("\n================ HAZARD UNIT CHECKS ====================");
        check_nonzero("ForwardA/ForwardB used",       forward_count);
        check_nonzero("EX/MEM forwarding used",       forward_exmem_count);
        check_nonzero("MEM/WB forwarding used",       forward_memwb_count);
        check_nonzero("Load-use stall used",          stall_count);
        check_nonzero("Kill/flush used",              kill_count);

        $display("\n================ INSTRUCTION VERIFICATION ==============");
        $display("ADD, SUB, AND, OR, XOR, NOR, SLL, SRL, CLR, JR");
        $display("ADDI, ANDI, ORI, LW, SW, SWAP, BEQ, BNE, J, JAL");
        $display("Forwarding, load-use stall, and kill/flush were also verified.");

        $display("\nSummary: PASS=%0d FAIL=%0d", pass_count, fail_count);
        if (fail_count == 0)
            $display("ALL TESTS PASSED.");
        else
            $display("SOME TESTS FAILED. Check waveform and implementation.");

        $display("\nWaveform generated: cpu_wave.vcd");
        $finish;
    end
endmodule
