ENCS4370 Computer Architecture - Project 2
32-bit RISC Processor in Verilog HDL

This project implements a simplified 32-bit RISC processor using Verilog HDL according to the required Project 2 ISA. The processor uses a 5-stage pipeline:

IF, ID, EX, MEM, WB

The design supports the required R-Type, I-Type, and J-Type instructions, uses 16 registers R0-R15, and keeps R0 hardwired to zero.

Bonus features included:

* ForwardA / ForwardB forwarding
* EX/MEM and MEM/WB forwarding
* Load-use hazard stall
* Kill/flush for branch and jump hazards

Main Files:

* alu.v: ALU operations
* regfile.v: 16-register file with R0 fixed to zero
* instruction_memory.v: loads program.mem
* data_memory.v: data memory for LW, SW, and SWAP
* control_unit.v: main control signals
* cpu.v: full 5-stage pipelined CPU
* cpu_tb.v: testbench
* program.asm: assembly test program
* program.mem: machine code file

Compile:
iverilog -g2012 -o cpu_sim alu.v regfile.v instruction_memory.v data_memory.v control_unit.v cpu.v cpu_tb.v

Run:
vvp cpu_sim

Expected Result:
Summary: PASS=25 FAIL=0
ALL TESTS PASSED.

Waveform:
The simulation generates cpu_wave.vcd.
Open it using Surfer in VS Code.

Important waveform signals:
clk, reset, dbg_pc, dbg_if_inst, dbg_id_inst, dbg_ex_inst, dbg_mem_inst, dbg_wb_inst, dbg_forward_a, dbg_forward_b, dbg_stall, dbg_kill.

Verified Instructions:
ADD, SUB, AND, OR, XOR, NOR, SLL, SRL, CLR, JR, ADDI, ANDI, ORI, LW, SW, SWAP, BEQ, BNE, J, JAL.
