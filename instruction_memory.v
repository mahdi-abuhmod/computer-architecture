`timescale 1ns/1ps

module instruction_memory(
    input  [31:0] addr,
    output [31:0] instruction
);
    reg [31:0] mem [0:255];
    integer i;

    initial begin
        for (i = 0; i < 256; i = i + 1)
            mem[i] = 32'h20000000; // NOP = CLR R0
        $readmemh("program.mem", mem);
    end

    // Word-addressed instruction memory. PC is an instruction index.
    assign instruction = mem[addr[7:0]];
endmodule
