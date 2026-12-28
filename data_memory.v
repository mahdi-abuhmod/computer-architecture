`timescale 1ns/1ps

module data_memory(
    input         clk,
    input         mem_read,
    input         mem_write,
    input  [31:0] addr,
    input  [31:0] write_data,
    output [31:0] read_data
);
    reg [31:0] mem [0:255];
    integer i;

    initial begin
        for (i = 0; i < 256; i = i + 1)
            mem[i] = 32'b0;
        mem[1] = 32'd100; // used by SWAP test
    end

    // Word-addressed data memory.
    assign read_data = mem[addr[7:0]];

    always @(posedge clk) begin
        if (mem_write)
            mem[addr[7:0]] <= write_data;
    end
endmodule
