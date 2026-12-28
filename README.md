# 32-bit Pipelined RISC Processor

This is our Project 2 for Computer Architecture (ENCS4370) at Birzeit University. We designed a simplified 32-bit RISC processor in Verilog HDL and tested it using an assembly program and a Verilog testbench.

## What we built

The CPU has five pipeline stages: instruction fetch (IF), instruction decode (ID), execute (EX), memory access (MEM) and write-back (WB). It uses 16 registers, with R0 hardwired to zero, and supports arithmetic, logic, shift, memory and control-flow instructions from the course ISA.

We also implemented forwarding from EX/MEM and MEM/WB, a load-use stall, and branch/jump flush logic to handle pipeline hazards.

## Files

- [CPU datapath and pipeline](cpu.v)
- [ALU](alu.v), [register file](regfile.v) and [control unit](control_unit.v)
- [Instruction memory](instruction_memory.v) and [data memory](data_memory.v)
- [Testbench](cpu_tb.v), [assembly program](program.asm) and [machine code](program.mem)
- [Original simulation output](simulation_output.txt) and [waveform](cpu_wave.vcd)
- [Original project report](ENCS4370_Project2_Report_1232703_1230196_1231609.pdf)
- [Original project README](README.txt)

## Running the simulation

With Icarus Verilog installed, run the following from the repository directory:

```bash
iverilog -g2012 -o cpu_sim alu.v regfile.v instruction_memory.v data_memory.v control_unit.v cpu.v cpu_tb.v
vvp cpu_sim
```

The simulation generates `cpu_wave.vcd`, which can be opened with a VCD waveform viewer such as Surfer.

The original submission reports **25 passed checks and 0 failed checks**, covering final register values, memory values, forwarding, stalls and flushes. These are the saved results for the course test program, not a new verification run. We did not synthesize the design onto an FPGA, and our tests were limited to targeted instruction sequences.

## Team

Mahdi Abu Hmod, Monther Al Haj and Mahmod Abu Omar.

My contribution, as described in the project report, included Verilog implementation, simulation testing, waveform analysis and report preparation.

This is a university coursework project. The original report retains team credits and student information; review these before any public release.
