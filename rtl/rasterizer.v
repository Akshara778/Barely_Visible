module rasterizer #(
    parameter A = 24,
    parameter B = 24,
    parameter SIZE = 512
) (
    input clk,
    input rst,
    input start,
    input signed [A + B - 1 : 0] min_x,
    input signed [A + B - 1 : 0] max_x,
    input signed [A + B - 1 : 0] min_y,
    input signed [A + B - 1 : 0] max_y,
    input signed [A + B - 1 : 0] area_pab_start,
    input signed [A + B - 1 : 0] area_pbc_start,
    input signed [A + B - 1 : 0] area_pca_start,
    input signed [A + B - 1 : 0] dx_ab,
    input signed [A + B - 1 : 0] dx_bc,
    input signed [A + B - 1 : 0] dx_ca,
    input signed [A + B - 1 : 0] dy_ab,
    input signed [A + B - 1 : 0] dy_bc,
    input signed [A + B - 1 : 0] dy_ca,
    input signed [A + B - 1 : 0] bias_ab,
    input signed [A + B - 1 : 0] bias_bc,
    input signed [A + B - 1 : 0] bias_ca,
    output reg signed [A + B - 1 : 0] x,
    output reg signed [A + B - 1 : 0] y,
    output reg signed [A + B - 1 : 0] area_pab,
    output reg signed [A + B - 1 : 0] area_pbc,
    output reg signed [A + B - 1 : 0] area_pca,
    output is_inside,
    output done
);

    reg [1 : 0] state;

    reg signed [A + B - 1 : 0] row_ab, row_bc, row_ca;

    assign done = (state == 2);
    assign is_inside = (state == 1) && (area_pab + bias_ab >= 0) && (area_pbc + bias_bc >= 0) && (area_pca + bias_ca >= 0);
    
    always @(posedge clk) begin
        if(rst) begin
            state <= 0;
            area_pab <= 0;
            area_pbc <= 0;
            area_pca <= 0;
            x <= 0;
            y <= 0;
            row_ab <= 0;
            row_bc <= 0;
            row_ca <= 0;
        end
        else begin
            case(state)
                0 : begin //reset
                    if(start) begin
                        x <= min_x;
                        y <= min_y;
                        area_pab <= area_pab_start;
                        area_pbc <= area_pbc_start;
                        area_pca <= area_pca_start;
                        row_ab <= area_pab_start;
                        row_bc <= area_pbc_start;
                        row_ca <= area_pca_start;
                        state <= 1;
                    end
                end
                1 : begin //rasterize
                    if(x < max_x) begin
                        x <= x + (1 << B);
                        area_pab <= area_pab + dx_ab;
                        area_pbc <= area_pbc + dx_bc;
                        area_pca <= area_pca + dx_ca;
                    end
                    else if(y < max_y) begin
                        x <= min_x;
                        y <= y + (1 << B);
                        row_ab <= row_ab + dy_ab;
                        row_bc <= row_bc + dy_bc;
                        row_ca <= row_ca + dy_ca;
                        area_pab <= row_ab + dy_ab;
                        area_pbc <= row_bc + dy_bc;
                        area_pca <= row_ca + dy_ca;
                    end
                    else state <= 2;
                end
                2 : state <= 0; //done
                default : state <= 0;
            endcase
        end
    end

endmodule