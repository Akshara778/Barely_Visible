module triangle_setup #(
    parameter A = 24,
    parameter B = 24,
    parameter SIZE = 512
) (
    input signed [2 * (A + B) - 1 : 0] a,
    input signed [2 * (A + B) - 1 : 0] b,
    input signed [2 * (A + B) - 1 : 0] c,
    input signed [A + B - 1 : 0] inv_d_a,
    input signed [A + B - 1 : 0] inv_d_b,
    input signed [A + B - 1 : 0] inv_d_c,
    input signed [A + B - 1 : 0] br_a,
    input signed [A + B - 1 : 0] br_b,
    input signed [A + B - 1 : 0] br_c,
    input [2 * (A + B) - 1 : 0] uv_a,
    input [2 * (A + B) - 1 : 0] uv_b,
    input [2 * (A + B) - 1 : 0] uv_c,
    output signed [A + B - 1 : 0] min_x,
    output signed [A + B - 1 : 0] max_x,
    output signed [A + B - 1 : 0] min_y,
    output signed [A + B - 1 : 0] max_y,
    output signed [A + B - 1 : 0] area_pab_start,
    output signed [A + B - 1 : 0] area_pbc_start,
    output signed [A + B - 1 : 0] area_pca_start,
    output signed [A + B - 1 : 0] dx_ab,
    output signed [A + B - 1 : 0] dx_bc,
    output signed [A + B - 1 : 0] dx_ca,
    output signed [A + B - 1 : 0] dy_ab,
    output signed [A + B - 1 : 0] dy_bc,
    output signed [A + B - 1 : 0] dy_ca,
    output signed [A + B - 1 : 0] bias_ab,
    output signed [A + B - 1 : 0] bias_bc,
    output signed [A + B - 1 : 0] bias_ca,
    output signed [A + B - 1 : 0] area,
    output signed [A + B - 1 : 0] inv_d_a_out,
    output signed [A + B - 1 : 0] inv_d_b_out,
    output signed [A + B - 1 : 0] inv_d_c_out,
    output signed [A + B - 1 : 0] br_a_out,
    output signed [A + B - 1 : 0] br_b_out,
    output signed [A + B - 1 : 0] br_c_out,
    output [2 * (A + B) - 1 : 0] uv_a_out,
    output [2 * (A + B) - 1 : 0] uv_b_out,
    output [2 * (A + B) - 1 : 0] uv_c_out,
    output valid
);

    localparam W = A + B;
    localparam signed [W - 1 : 0] MAX_COORD = 1000 << B;

    assign inv_d_a_out = inv_d_a;
    assign inv_d_b_out = inv_d_c;
    assign inv_d_c_out = inv_d_b;
    assign br_a_out = br_a;
    assign br_b_out = br_c;
    assign br_c_out = br_b;
    assign uv_a_out = uv_a;
    assign uv_b_out = uv_c;
    assign uv_c_out = uv_b;

    wire signed [W - 1 : 0] a_x = a[2 * W - 1 -: W], a_y = a[W - 1 : 0];
    wire signed [W - 1 : 0] b_x = b[2 * W - 1 -: W], b_y = b[W - 1 : 0];
    wire signed [W - 1 : 0] c_x = c[2 * W - 1 -: W], c_y = c[W - 1 : 0];

    wire signed [W - 1 : 0] min_x_unclipped = (a_x < b_x) ? ((a_x < c_x) ? a_x : c_x) : ((b_x < c_x) ? b_x : c_x);
    wire signed [W - 1 : 0] max_x_unclipped = (a_x > b_x) ? ((a_x > c_x) ? a_x : c_x) : ((b_x > c_x) ? b_x : c_x);
    wire signed [W - 1 : 0] min_y_unclipped = (a_y < b_y) ? ((a_y < c_y) ? a_y : c_y) : ((b_y < c_y) ? b_y : c_y);
    wire signed [W - 1 : 0] max_y_unclipped = (a_y > b_y) ? ((a_y > c_y) ? a_y : c_y) : ((b_y > c_y) ? b_y : c_y);

    wire signed [W : 0] ab_x = b_x - a_x, ab_y = b_y - a_y;
    wire signed [W : 0] bc_x = c_x - b_x, bc_y = c_y - b_y;
    wire signed [W : 0] ac_x = c_x - a_x, ac_y = c_y - a_y;

    assign min_x = min_x_unclipped[W - 1] ? 0 : min_x_unclipped;
    assign max_x = (max_x_unclipped > ((SIZE - 1) << B)) ? ((SIZE - 1) << B) : max_x_unclipped;
    assign min_y = min_y_unclipped[W - 1] ? 0 : min_y_unclipped;
    assign max_y = (max_y_unclipped > ((SIZE - 1) << B)) ? ((SIZE - 1) << B) : max_y_unclipped;

    wire signed [2 * W : 0] area_abc = (ab_x * ac_y) - (ab_y * ac_x);
    wire signed [2 * W : 0] area_neg = -area_abc;
    assign area = area_neg[B +: W];
    
    wire in_range = (min_x_unclipped >= -MAX_COORD) && (max_x_unclipped <= MAX_COORD) && (min_y_unclipped >= -MAX_COORD) && (max_y_unclipped <= MAX_COORD);
    
    assign valid = area_abc[2 * W] && in_range && (min_x <= max_x) && (min_y <= max_y);

    //from this point, b and c are swapped
    
    wire signed [W : 0] ap_x = min_x - a_x, ap_y = min_y - a_y;
    wire signed [W : 0] bp_x = min_x - c_x, bp_y = min_y - c_y;
    wire signed [W : 0] cp_x = min_x - b_x, cp_y = min_y - b_y; 

    wire signed [2 * W + 2 : 0] area_pab_full, area_pbc_full, area_pca_full;
    
    assign area_pab_full = ((ap_x * bp_y) - (ap_y * bp_x)) >>> B;
    assign area_pbc_full = ((bp_x * cp_y) - (bp_y * cp_x)) >>> B;
    assign area_pca_full = ((cp_x * ap_y) - (cp_y * ap_x)) >>> B;
    assign area_pab_start = area_pab_full[W - 1 : 0];
    assign area_pbc_start = area_pbc_full[W - 1 : 0];
    assign area_pca_start = area_pca_full[W - 1 : 0];

    wire is_top_left_ab = ((ac_y == 0) && (ac_x > 0)) || (ac_y < 0);
    wire is_top_left_bc = ((bc_y == 0) && (bc_x < 0)) || (bc_y > 0);
    wire is_top_left_ca = ((ab_y == 0) && (ab_x < 0)) || (ab_y > 0);

    assign bias_ab = is_top_left_ab ? 0 : -1;
    assign bias_bc = is_top_left_bc ? 0 : -1;
    assign bias_ca = is_top_left_ca ? 0 : -1;

    assign dx_ab = a_y - c_y, dy_ab = c_x - a_x;
    assign dx_bc = c_y - b_y, dy_bc = b_x - c_x;
    assign dx_ca = b_y - a_y, dy_ca = a_x - b_x;

endmodule