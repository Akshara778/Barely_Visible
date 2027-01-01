module pixel_render #(
    parameter A = 24,
    parameter B = 24,
    parameter SIZE = 512,
    parameter BRI_WIDTH = 8,
    parameter TEX_W = 512,
    parameter TEX_H = 512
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
    input [2 * (A + B) - 1 : 0] uv_a,
    input [2 * (A + B) - 1 : 0] uv_b,
    input [2 * (A + B) - 1 : 0] uv_c,
    input signed [A + B - 1 : 0] zbuf_din,
    input [3 * BRI_WIDTH - 1 : 0] tex_din,
    output [2 * $clog2(SIZE) - 1 : 0] raddr,
    output [2 * $clog2(SIZE) - 1 : 0] waddr,
    output [$clog2(TEX_W * TEX_H) - 1 : 0] tex_addr,
    output [A + B - 1 : 0] zbuf_dout,
    output [3 * BRI_WIDTH - 1 : 0] framebuf_dout,
    output we

);

    localparam W = A + B;

    wire signed [W - 1 + B : 0] w_a = (area_pbc << B) / area_abc;
    wire signed [W - 1 + B : 0] w_b = (area_pca << B) / area_abc;
    wire signed [W - 1 + B : 0] w_c = (area_pab << B) / area_abc;
    wire signed [2 * W + 1 : 0] inv_d_full = (inv_d_a * w_a + inv_d_b * w_b + inv_d_c * w_c) >>> B;
    wire signed [W - 1 : 0] inv_d = inv_d_full[W - 1 : 0];
    wire signed [2 * W + 1 : 0] br_full = (br_a * w_a + br_b * w_b + br_c * w_c) / inv_d;
    wire [BRI_WIDTH - 1 : 0] br = (br_full > (255 << B)) ? 255 : (br_full + (1 << (B - 1))) >> B;
    
    wire signed [W - 1 : 0] u_a = uv_a[2 * W - 1 -: W], v_a = uv_a[W - 1 : 0];
    wire signed [W - 1 : 0] u_b = uv_b[2 * W - 1 -: W], v_b = uv_b[W - 1 : 0];
    wire signed [W - 1 : 0] u_c = uv_c[2 * W - 1 -: W], v_c = uv_c[W - 1 : 0];
    wire signed [2 * W + 1 : 0] u_full = (u_a * w_a + u_b * w_b + u_c * w_c) / inv_d;
    wire signed [2 * W + 1 : 0] v_full = (v_a * w_a + v_b * w_b + v_c * w_c) / inv_d;
    wire signed [2 * W + 1 : 0] tx_full = (u_full * (TEX_W - 1) + (1 << (B - 1))) >>> B;
    wire signed [2 * W + 1 : 0] ty_full = (((1 << B) - v_full) * (TEX_H - 1) + (1 << (B - 1))) >>> B;
    wire [$clog2(TEX_W) - 1 : 0] tx = tx_full < 0 ? 0 : (tx_full > (TEX_W - 1) ? (TEX_W - 1) : (tx_full[$clog2(TEX_W) - 1 : 0]));
    wire [$clog2(TEX_H) - 1 : 0] ty = ty_full < 0 ? 0 : (ty_full > (TEX_H - 1) ? (TEX_H - 1) : (ty_full[$clog2(TEX_H) - 1 : 0]));

    wire [BRI_WIDTH - 1 : 0] r = tex_din[3 * BRI_WIDTH - 1 -: BRI_WIDTH];
    wire [BRI_WIDTH - 1 : 0] g = tex_din[2 * BRI_WIDTH - 1 -: BRI_WIDTH];
    wire [BRI_WIDTH - 1 : 0] b = tex_din[BRI_WIDTH - 1 : 0];
    wire [BRI_WIDTH - 1 : 0] red, green, blue;

    reg signed [W - 1 : 0] inv_d_reg;
    reg [2 * $clog2(SIZE) - 1 : 0] raddr_reg;
    reg [BRI_WIDTH - 1 : 0] br_reg;
    reg is_inside_reg;

    assign tex_addr = {ty, tx};
    assign raddr = {y[B +: $clog2(SIZE)], x[B +: $clog2(SIZE)]};
    assign we = is_inside_reg && (inv_d_reg > zbuf_din);
    assign waddr = raddr_reg;
    assign zbuf_dout = inv_d_reg;
    assign red = ((r * br_reg + 127) / 255) > 255 ? 255 : ((r * br_reg + 127) / 255);
    assign green = ((g * br_reg + 127) / 255) > 255 ? 255 : ((g * br_reg + 127) / 255);
    assign blue = ((b * br_reg + 127) / 255) > 255 ? 255 : ((b * br_reg + 127) / 255);
    assign framebuf_dout = {red, green, blue};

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