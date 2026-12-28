`timescale 1ns/1ps

module regfile(
    input         clk,
    input         reset,
    input  [3:0]  read_reg1,
    input  [3:0]  read_reg2,
    input  [3:0]  write_reg,
    input  [31:0] write_data,
    input         reg_write,
    output [31:0] read_data1,
    output [31:0] read_data2
);
    reg [31:0] regs [0:15];
    integer i;

    always @(posedge clk or posedge reset) begin
        if (reset) begin
            for (i = 0; i < 16; i = i + 1)
                regs[i] <= 32'b0;
        end else begin
            if (reg_write && (write_reg != 4'd0))
                regs[write_reg] <= write_data;
            regs[0] <= 32'b0;
        end
    end

    assign read_data1 = (read_reg1 == 4'd0) ? 32'b0 : regs[read_reg1];
    assign read_data2 = (read_reg2 == 4'd0) ? 32'b0 : regs[read_reg2];
endmodule
