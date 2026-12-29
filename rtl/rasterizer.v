module rasterizer #(
    parameter A = 24,
    parameter B = 24,
    parameter SIZE = 512
) (
    input clk,
    input rst,
    input [A + B - 1 : 0] area_pab_start,
    input [A + B - 1 : 0] area_pbc_start,
    input [A + B - 1 : 0] area_pca_start,
    input [A + B - 1 : 0] x_step,
    input [A + B - 1 : 0] y_step,
    input [A + B - 1 : 0] bias_ab,
    input [A + B - 1 : 0] bias_bc,
    input [A + B - 1 : 0] bias_ca,
    output reg
);

    always @(posedge clk) begin
        if(rst) begin

        end
    end

endmodule