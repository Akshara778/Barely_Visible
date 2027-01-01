module renderer_top #(
    parameter A = 24,
    parameter B = 24,
    parameter real F = 443.405,
    parameter real NEAR = 10,
    parameter BRI_WIDTH = 8,
    parameter PARAM_PATH = "hex/params.hex",
    parameter VERTS_PATH = "hex/verts.hex",
    parameter TRI_PATH = "hex/triangles.hex",
    parameter NORM_PATH = "hex/normals.hex",
    parameter UV_PATH = "hex/uvs.hex",
    parameter TEX_PATH = "hex/texture.hex",
    parameter NUM_VERTS = 2000,
    parameter NUM_TRIANGLES = 4000,
    parameter SIZE = 512,
    parameter TEX_W = 512,
    parameter TEX_H = 512
) (
    input clk,
    input rst,
    input start,
    output frame_done,
    output [31 : 0] cycle_count
);

    localparam W = A + B;

    wire [2 * $clog2(SIZE) - 1 : 0] w_addr, r_addr, render_waddr, clear_addr;
    wire clearing, we, render_we, all_done, fetch, rast_start, rast_done, is_inside;
    wire proj_a_valid, proj_b_valid, proj_c_valid, valid_triangle, tri_valid;
    wire signed [W - 1 : 0] zbuf_din, render_zbuf_dout, zbuf_dout, d_inv_a, d_inv_b, d_inv_c;
    wire [3 * BRI_WIDTH - 1 : 0] fbuf_din, render_fbuf_dout, fbuf_dout;
    wire signed [3 * W - 1 : 0] v_row1, v_row2, v_row3, n_row1, n_row2, n_row3, t, light;
    wire signed [3 * W - 1 : 0] v_a, v_b, v_c, n_a, n_b, n_c, v_out_a, v_out_b, v_out_c, n_out_a, n_out_b, n_out_c;
    wire signed [W - 1 : 0] intensity, ambient, brightness_a, brightness_b, brightness_c, br_a, br_b, br_c;
    wire signed [2 * W - 1 : 0] a, b, c, br_a_full, br_b_full, br_c_full;
    wire signed [W - 1 : 0] min_x, max_x, min_y, max_y, area_pab_start, area_pbc_start, area_pca_start;
    wire signed [W - 1 : 0] dx_ab, dx_bc, dx_ca, dy_ab, dy_bc, dy_ca, bias_ab, bias_bc, bias_ca, area;
    wire signed [W - 1 : 0] inv_d_a_out, inv_d_b_out, inv_d_c_out, br_a_out, br_b_out, br_c_out;
    wire signed [W - 1 : 0] x, y, area_pab, area_pbc, area_pca;
    wire signed [2 * W - 1 : 0] uv0, uv1, uv2, uv_a, uv_b, uv_c, uv_a_out, uv_b_out, uv_c_out;
    wire signed [2 * W - 1 : 0] u_a_full, v_a_full, u_b_full, v_b_full, u_c_full, v_c_full;
    wire [$clog2(TEX_W * TEX_H) - 1 : 0] tex_addr;
    wire [3 * BRI_WIDTH - 1 : 0] tex_din;

    assign w_addr = clearing ? clear_addr : render_waddr;
    assign we = clearing ? 1 : render_we;
    assign zbuf_din = clearing ? 0 : render_zbuf_dout;
    assign fbuf_din = clearing ? 0 : render_fbuf_dout;
    
    assign br_a_full = (brightness_a * d_inv_a) >>> B;
    assign br_b_full = (brightness_b * d_inv_b) >>> B;
    assign br_c_full = (brightness_c * d_inv_c) >>> B;
    assign br_a = br_a_full[W - 1 : 0];
    assign br_b = br_b_full[W - 1 : 0];
    assign br_c = br_c_full[W - 1 : 0];
    assign u_a_full = ($signed(uv0[2 * W - 1 -: W]) * d_inv_a) >>> B;
    assign v_a_full = ($signed(uv0[W - 1 : 0]) * d_inv_a) >>> B;
    assign u_b_full = ($signed(uv1[2 * W - 1 -: W]) * d_inv_b) >>> B;
    assign v_b_full = ($signed(uv1[W - 1 : 0]) * d_inv_b) >>> B;
    assign u_c_full = ($signed(uv2[2 * W - 1 -: W]) * d_inv_c) >>> B;
    assign v_c_full = ($signed(uv2[W - 1 : 0]) * d_inv_c) >>> B;
    assign uv_a = {u_a_full[W - 1 : 0], v_a_full[W - 1 : 0]};
    assign uv_b = {u_b_full[W - 1 : 0], v_b_full[W - 1 : 0]};
    assign uv_c = {u_c_full[W - 1 : 0], v_c_full[W - 1 : 0]};


    assign tri_valid = proj_a_valid && proj_b_valid && proj_c_valid && valid_triangle;


    buffer #(
        .WIDTH(BRI_WIDTH * 3),
        .SIZE(SIZE)
    ) framebuf (
        .clk(clk),
        .we(we),
        .w_addr(w_addr),
        .din(fbuf_din),
        .r_addr(r_addr),
        .dout(fbuf_dout)
    );

    buffer #(
        .WIDTH(W),
        .SIZE(SIZE)
    ) zbuf (
        .clk(clk),
        .we(we),
        .w_addr(w_addr),
        .din(zbuf_din),
        .r_addr(r_addr),
        .dout(zbuf_dout)
    );

    frame_params #(
        .A(A),
        .B(B),
        .PARAM_PATH(PARAM_PATH)
    ) params (
        .v_row1(v_row1),
        .v_row2(v_row2),
        .v_row3(v_row3),
        .t(t),
        .n_row1(n_row1),
        .n_row2(n_row2),
        .n_row3(n_row3),
        .light(light),
        .intensity(intensity),
        .ambient(ambient)
    );

    lighting #(
        .A(A),
        .B(B)
    ) l_a (
        .normal(n_out_a),
        .light(light),
        .intensity(intensity),
        .ambient(ambient),
        .brightness(brightness_a)
    );

    lighting #(
        .A(A),
        .B(B)
    ) l_b (
        .normal(n_out_b),
        .light(light),
        .intensity(intensity),
        .ambient(ambient),
        .brightness(brightness_b)
    );

    lighting #(
        .A(A),
        .B(B)
    ) l_c (
        .normal(n_out_c),
        .light(light),
        .intensity(intensity),
        .ambient(ambient),
        .brightness(brightness_c)
    );

    mesh #(
        .VERTS_PATH(VERTS_PATH),
        .TRI_PATH(TRI_PATH),
        .NORM_PATH(NORM_PATH),
        .UV_PATH(UV_PATH),
        .A(A),
        .B(B),
        .NUM_VERTS(NUM_VERTS),
        .NUM_TRIANGLES(NUM_TRIANGLES)
    ) mesh (
        .clk(clk),
        .rst(rst),
        .fetch(fetch),
        .v0(v_a),
        .v1(v_b),
        .v2(v_c),
        .n0(n_a),
        .n1(n_b),
        .n2(n_c),
        .uv0(uv0),
        .uv1(uv1),
        .uv2(uv2),
        .all_done(all_done)
    );

    pixel_render #(
        .A(A),
        .B(B),
        .SIZE(SIZE),
        .BRI_WIDTH(BRI_WIDTH),
        .TEX_W(TEX_W),
        .TEX_H(TEX_H)
    ) pixel_render (
        .clk(clk),
        .rst(rst),
        .is_inside(is_inside),
        .x(x),
        .y(y),
        .area_pab(area_pab),
        .area_pbc(area_pbc),
        .area_pca(area_pca),
        .area_abc(area),
        .inv_d_a(inv_d_a_out),
        .inv_d_b(inv_d_b_out),
        .inv_d_c(inv_d_c_out),
        .br_a(br_a_out),
        .br_b(br_b_out),
        .br_c(br_c_out),
        .uv_a(uv_a_out),
        .uv_b(uv_b_out),
        .uv_c(uv_c_out),
        .zbuf_din(zbuf_dout),
        .tex_din(tex_din),
        .raddr(r_addr),
        .waddr(render_waddr),
        .tex_addr(tex_addr),
        .zbuf_dout(render_zbuf_dout),
        .framebuf_dout(render_fbuf_dout),
        .we(render_we)  
    );

    project #(
        .A(A),
        .B(B),
        .F(F),
        .NEAR(NEAR),
        .SIZE(SIZE)
    ) p_a (
        .clk(clk),
        .rst(rst),
        .p_3d(v_out_a),
        .p_screen(a),
        .d_inv(d_inv_a),
        .valid(proj_a_valid)
    );

    project #(
        .A(A),
        .B(B),
        .F(F),
        .NEAR(NEAR),
        .SIZE(SIZE)
    ) p_b (
        .clk(clk),
        .rst(rst),
        .p_3d(v_out_b),
        .p_screen(b),
        .d_inv(d_inv_b),
        .valid(proj_b_valid)
    );

    project #(
        .A(A),
        .B(B),
        .F(F),
        .NEAR(NEAR),
        .SIZE(SIZE)
    ) p_c (
        .clk(clk),
        .rst(rst),
        .p_3d(v_out_c),
        .p_screen(c),
        .d_inv(d_inv_c),
        .valid(proj_c_valid)
    );

    rasterizer #(
        .A(A),
        .B(B),
        .SIZE(SIZE)
    ) rasterizer (
        .clk(clk),
        .rst(rst),
        .start(rast_start),
        .min_x(min_x),
        .max_x(max_x),
        .min_y(min_y),
        .max_y(max_y),
        .area_pab_start(area_pab_start),
        .area_pbc_start(area_pbc_start),
        .area_pca_start(area_pca_start),
        .dx_ab(dx_ab),
        .dx_bc(dx_bc),
        .dx_ca(dx_ca),
        .dy_ab(dy_ab),
        .dy_bc(dy_bc),
        .dy_ca(dy_ca),
        .bias_ab(bias_ab),
        .bias_bc(bias_bc),
        .bias_ca(bias_ca),
        .x(x),
        .y(y),
        .area_pab(area_pab),
        .area_pbc(area_pbc),
        .area_pca(area_pca),
        .is_inside(is_inside),
        .done(rast_done)
    );

    render_frame #(
        .SIZE(SIZE)
    ) render_frame (
        .clk(clk),
        .rst(rst),
        .start(start),
        .tri_valid(tri_valid),
        .rast_done(rast_done),
        .all_done(all_done),
        .clearing(clearing),
        .fetch(fetch),
        .rast_start(rast_start),
        .frame_done(frame_done),
        .cycle_count(cycle_count),
        .clear_addr(clear_addr)
    );

    texture #(
        .TEX_PATH(TEX_PATH),
        .TEX_W(TEX_W),
        .TEX_H(TEX_H),
        .BRI_WIDTH(BRI_WIDTH)
    ) texture (
        .clk(clk),
        .rst(rst),
        .addr(tex_addr),
        .color(tex_din)
    );

    triangle_setup #(
        .A(A),
        .B(B),
        .SIZE(SIZE)
    ) triangle_setup (
        .a(a),
        .b(b),
        .c(c),
        .inv_d_a(d_inv_a),
        .inv_d_b(d_inv_b),
        .inv_d_c(d_inv_c),
        .br_a(br_a),
        .br_b(br_b),
        .br_c(br_c),
        .uv_a(uv_a),
        .uv_b(uv_b),
        .uv_c(uv_c),
        .min_x(min_x),
        .max_x(max_x),
        .min_y(min_y),
        .max_y(max_y),
        .area_pab_start(area_pab_start),
        .area_pbc_start(area_pbc_start),
        .area_pca_start(area_pca_start),
        .dx_ab(dx_ab),
        .dx_bc(dx_bc),
        .dx_ca(dx_ca),
        .dy_ab(dy_ab),
        .dy_bc(dy_bc),
        .dy_ca(dy_ca),
        .bias_ab(bias_ab),
        .bias_bc(bias_bc),
        .bias_ca(bias_ca),
        .area(area),
        .inv_d_a_out(inv_d_a_out),
        .inv_d_b_out(inv_d_b_out),
        .inv_d_c_out(inv_d_c_out),
        .br_a_out(br_a_out),
        .br_b_out(br_b_out),
        .br_c_out(br_c_out),
        .uv_a_out(uv_a_out),
        .uv_b_out(uv_b_out),
        .uv_c_out(uv_c_out),
        .valid(valid_triangle)
    );

    vertex_transform #(
        .A(A),
        .B(B)
    ) vt_a (
        .clk(clk),
        .rst(rst),
        .v_in(v_a),
        .row1(v_row1),
        .row2(v_row2),
        .row3(v_row3),
        .t(t),
        .v_out(v_out_a)
    );

    vertex_transform #(
        .A(A),
        .B(B)
    ) vt_b (
        .clk(clk),
        .rst(rst),
        .v_in(v_b),
        .row1(v_row1),
        .row2(v_row2),
        .row3(v_row3),
        .t(t),
        .v_out(v_out_b)
    );

    vertex_transform #(
        .A(A),
        .B(B)
    ) vt_c (
        .clk(clk),
        .rst(rst),
        .v_in(v_c),
        .row1(v_row1),
        .row2(v_row2),
        .row3(v_row3),
        .t(t),
        .v_out(v_out_c)
    );

    vertex_transform #(
        .A(A),
        .B(B)
    ) nt_a (
        .clk(clk),
        .rst(rst),
        .v_in(n_a),
        .row1(n_row1),
        .row2(n_row2),
        .row3(n_row3),
        .t({3 * W {1'b0}}),
        .v_out(n_out_a)
    );

    vertex_transform #(
        .A(A),
        .B(B)
    ) nt_b (
        .clk(clk),
        .rst(rst),
        .v_in(n_b),
        .row1(n_row1),
        .row2(n_row2),
        .row3(n_row3),
        .t({3 * W {1'b0}}),
        .v_out(n_out_b)
    );

    vertex_transform #(
        .A(A),
        .B(B)
    ) nt_c (
        .clk(clk),
        .rst(rst),
        .v_in(n_c),
        .row1(n_row1),
        .row2(n_row2),
        .row3(n_row3),
        .t({3 * W {1'b0}}),
        .v_out(n_out_c)
    );

endmodule