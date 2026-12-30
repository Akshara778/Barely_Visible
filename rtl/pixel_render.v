module pixel_render #(
    parameter A = 24,
    parameter B = 24,
    parameter SIZE = 512,
    parameter BRI_WIDTH = 8
) (
    input clk,
    input rst,
    input is_inside,
    input signed [A + B - 1 : 0] x,
    input signed [A + B - 1 : 0] y,
    input signed [A + B - 1 : 0] area_pab,
    input signed [A + B - 1 : 0] area_pbc,
    input signed [A + B - 1 : 0] area_pca,
    input signed [A + B - 1 : 0] area_abc,
    input signed [A + B - 1 : 0] inv_d_a,
    input signed [A + B - 1 : 0] inv_d_b,
    input signed [A + B - 1 : 0] inv_d_c,
    input signed [A + B - 1 : 0] br_a,
    input signed [A + B - 1 : 0] br_b,
    input signed [A + B - 1 : 0] br_c,
    input signed [A + B - 1 : 0] zbuf_din,
    output [2 * $clog2(SIZE) - 1 : 0] raddr,
    output [2 * $clog2(SIZE) - 1 : 0] waddr,
    output [A + B - 1 : 0] zbuf_dout,
    output zbuf_we,
    output [BRI_WIDTH - 1 : 0] framebuf_dout,
    output framebuf_we

);

    localparam W = A + B;

    wire signed [W - 1 + B : 0] w_a = (area_pbc << B) / area_abc;
    wire signed [W - 1 + B : 0] w_b = (area_pca << B) / area_abc;
    wire signed [W - 1 + B : 0] w_c = (area_pab << B) / area_abc;
    wire signed [2 * W + 1 : 0] inv_d_full = (inv_d_a * w_a + inv_d_b * w_b + inv_d_c * w_c) >>> B;
    wire signed [W - 1 : 0] inv_d = inv_d_full[W - 1 : 0];
    wire signed [2 * W + 1 : 0] br_full = (br_a * w_a + br_b * w_b + br_c * w_c) / inv_d;
    wire [BRI_WIDTH - 1 : 0] br = (br_full > (255 << B)) ? 255 : br_full[B +: BRI_WIDTH];

    reg signed [W - 1 : 0] inv_d_reg;
    reg [2 * $clog2(SIZE) - 1 : 0] raddr_reg;
    reg [BRI_WIDTH - 1 : 0] br_reg;
    reg is_inside_reg;

    assign raddr = {y[B +: $clog2(SIZE)], x[B +: $clog2(SIZE)]};
    assign zbuf_we = is_inside_reg && (inv_d_reg > zbuf_din);
    assign framebuf_we = is_inside_reg && (inv_d_reg > zbuf_din);
    assign waddr = raddr_reg;
    assign zbuf_dout = inv_d_reg;
    assign framebuf_dout = br_reg;

    always @(posedge clk) begin
        if(rst) begin
            inv_d_reg <= 0;
            raddr_reg <= 0;
            is_inside_reg <= 0;
        end
        else begin
            inv_d_reg <= inv_d;
            is_inside_reg <= is_inside;
            raddr_reg <= raddr;
            br_reg <= br;
        end
    end

endmodule