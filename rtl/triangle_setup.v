module triangle_setup #(
    parameter A = 10,
    parameter B = 6,
    parameter SIZE = 512
) (
    input clk,
    input rst,
    input [3 * (A + B) - 1 : 0] a,
    input [3 * (A + B) - 1 : 0] b,
    input [3 * (A + B) - 1 : 0] c,
    output valid,
    output inside,
    output [3 * (A + B) - 1 : 0] p
);

    wire [A + B - 1 : 0] a_x = a[3 * (A + B) - 1 : 2 * (A + B)], a_y = a[2 * (A + B) - 1 : (A + B)], a_z = a[(A + B) - 1 : 0];
    wire [A + B - 1 : 0] b_x = b[3 * (A + B) - 1 : 2 * (A + B)], b_y = b[2 * (A + B) - 1 : (A + B)], b_z = b[(A + B) - 1 : 0];
    wire [A + B - 1 : 0] c_x = c[3 * (A + B) - 1 : 2 * (A + B)], c_y = c[2 * (A + B) - 1 : (A + B)], c_z = c[(A + B) - 1 : 0];

    wire [A + B - 1 : 0] ab_x = b_x - a_x, ab_y = b_y - a_y, ab_z = b_z - a_z;
    wire [A + B - 1 : 0] ac_x = c_x - a_x, ac_y = c_y - a_y, ac_z = c_z - a_z;

    wire [A + B - 1 : 0] area = (ab_x * ac_y) - (ab_y * ac_x);
    reg [A + B - 1 : 0] b_clk, c_clk, min_x, max_x, min_y, max_y;

    wire [A + B - 1 : 0] min_x_unclipped = (a_x < b_x) ? ((a_x < c_x) ? a_x : c_x) : ((b_x < c_x) ? b_x : c_x);
    wire [A + B - 1 : 0] max_x_unclipped = (a_x > b_x) ? ((a_x > c_x) ? a_x : c_x) : ((b_x > c_x) ? b_x : c_x);
    wire [A + B - 1 : 0] min_y_unclipped = (a_y < b_y) ? ((a_y < c_y) ? a_y : c_y) : ((b_y < c_y) ? b_y : c_y);
    wire [A + B - 1 : 0] max_y_unclipped = (a_y > b_y) ? ((a_y > c_y) ? a_y : c_y) : ((b_y > c_y) ? b_y : c_y);

    wire [A + B - 1 : 0] min_x = min_x_unclipped[A + B - 1] ? 0 : min_x_unclipped;
    wire [A + B - 1 : 0] max_x = (max_x_unclipped > ((SIZE - 1) << B)) ? ((SIZE - 1) << B) : max_x_unclipped;
    wire [A + B - 1 : 0] min_y = min_y_unclipped[A + B - 1] ? 0 : min_y_unclipped;
    wire [A + B - 1 : 0] max_y = (max_y_unclipped > ((SIZE - 1) << B)) ? ((SIZE - 1) << B) : max_y_unclipped;


    always @(posedge clk) begin
        if(rst) begin
            valid <= 0;
        end
        else begin
            if(area[A + B - 1] == 0) valid <= 0;
            else begin
                b_clk <= c_clk;
                c_clk <= b_clk;
                
            end
        end
    end

endmodule