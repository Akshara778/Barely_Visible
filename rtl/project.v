module project #(
    parameter A = 24,
    parameter B = 24,
    parameter real F = 443.405,
    parameter real NEAR = 10,
    parameter SIZE = 512
) (
    input clk,
    input rst,
    input signed [3 * (A + B) - 1 : 0] p_3d,
    output reg signed [2 * (A + B) - 1 : 0] p_screen,
    output reg signed [A + B - 1 : 0] d_inv,
    output reg valid
);

    localparam W = A + B;
    localparam signed [W - 1 : 0] F_fp = $rtoi(F * (1 << B));
    localparam signed [W - 1 : 0] NEAR_fp = $rtoi(NEAR * (1 << B));
    localparam CX = SIZE / 2, CY = SIZE / 2;

    wire signed [W - 1 : 0] x = p_3d[3 * W - 1 -: W], y = p_3d[2 * W - 1 -: W], d = p_3d[W - 1 : 0];
    wire signed [W - 1 : 0] d_safe = d > NEAR_fp ? d : NEAR_fp;
    wire signed [2 * W - 1 : 0] d_inv_full = (1 << (2 * B)) / d_safe;

    wire signed [2 * W - 1 : 0] x_screen = (((x * F_fp) / d_safe + (1 << (B - 1))) >>> B) + CX;
    wire signed [2 * W - 1 : 0] y_screen = (((-y * F_fp) / d_safe + (1 << (B - 1))) >>> B) + CY;

    always @(posedge clk) begin
        if(rst) begin
            p_screen <= 0;
            valid <= 0;
            d_inv <= 0;
        end
        else begin
            valid <= d > NEAR_fp;
            d_inv <= d_inv_full[W - 1 : 0];
            p_screen <= {x_screen[A - 1 : 0], {B{1'b0}}, y_screen[A - 1 : 0], {B{1'b0}}};
        end
    end

endmodule