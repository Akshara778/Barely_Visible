module buffer #(
    parameter WIDTH = 48,
    parameter SIZE = 512
) (
    input clk,
    input we,
    input [2 * $clog2(SIZE) - 1 : 0] w_addr,
    input signed [WIDTH - 1 : 0] din,
    input [2 * $clog2(SIZE) - 1 : 0] r_addr,
    output reg signed [WIDTH - 1 : 0] dout
);

    reg signed [WIDTH - 1 : 0] mem [0 : SIZE * SIZE - 1];

    always @(posedge clk) begin
        if(we) mem[w_addr] <= din;
        dout <= mem[r_addr];
    end

endmodule