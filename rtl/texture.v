module texture #(
    parameter TEX_PATH = "hex/texture.hex",
    parameter TEX_W = 512,
    parameter TEX_H = 512,
    parameter BRI_WIDTH = 8
) (
    input clk,
    input rst,
    input [$clog2(TEX_W * TEX_H) - 1 : 0] addr,
    output reg [3 * BRI_WIDTH - 1 : 0] color
);

    reg [3 * BRI_WIDTH - 1 : 0] tex_mem [0 : TEX_W * TEX_H - 1];

    initial $readmemh(TEX_PATH, tex_mem);

    always @(posedge clk) begin
        if(rst) color <= 0;
        else color <= tex_mem[addr];
    end

endmodule