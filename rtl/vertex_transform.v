module vertex_transform #(
    parameter A = 24,
    parameter B = 24
) (
    input clk,
    input rst,
    input signed [3 * (A + B) - 1 : 0] v_in,
    input signed [3 * (A + B) - 1 : 0] row1,
    input signed [3 * (A + B) - 1 : 0] row2,
    input signed [3 * (A + B) - 1 : 0] row3,
    input signed [3 * (A + B) - 1 : 0] t,
    output reg signed [3 * (A + B) - 1 : 0] v_out
);

    localparam W = A + B;

    wire signed [W - 1 : 0] v11, v12, v13, v21, v22, v23, v31, v32, v33, x, y, z, tx, ty, tz;
    wire signed [2 * W + 3 : 0] x_out, y_out, z_out; 

    assign x = v_in[3 * W - 1 -: W];
    assign y = v_in[2 * W - 1 -: W];
    assign z = v_in[W - 1 : 0];
    assign tx = t[3 * W - 1 -: W];
    assign ty = t[2 * W - 1 -: W];
    assign tz = t[W - 1 : 0];
    assign v11 = row1[3 * W - 1 -: W];
    assign v12 = row1[2 * W - 1 -: W];
    assign v13 = row1[W - 1 : 0];
    assign v21 = row2[3 * W - 1 -: W];
    assign v22 = row2[2 * W - 1 -: W];
    assign v23 = row2[W - 1 : 0];
    assign v31 = row3[3 * W - 1 -: W];
    assign v32 = row3[2 * W - 1 -: W];
    assign v33 = row3[W - 1 : 0];

    assign x_out = v11 * x + v12 * y + v13 * z + (tx << B);
    assign y_out = v21 * x + v22 * y + v23 * z + (ty << B);
    assign z_out = v31 * x + v32 * y + v33 * z + (tz << B);

    always @(posedge clk) begin
        if(rst) begin
            v_out <= 0;
        end
        else begin
            v_out <= {(x_out >>> B)[W - 1 : 0], (y_out >>> B)[W - 1 : 0], (z_out >>> B)[W - 1 : 0]};
        end
    end

endmodule