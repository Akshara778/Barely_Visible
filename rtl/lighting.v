module lighting #(
    parameter A = 24,
    parameter B = 24
) (
    input signed [3 * (A + B) - 1 : 0] normal,
    input signed [3 * (A + B) - 1 : 0] light,
    input signed [A + B - 1 : 0] intensity,
    input signed [A + B - 1 : 0] ambient,
    output signed [A + B - 1 : 0] brightness

);

    localparam W = A + B;

    wire signed [W - 1 : 0] n_x = normal[3 * W - 1 -: W], n_y = normal[2 * W - 1 -: W], n_z = normal[W - 1 : 0];
    wire signed [W - 1 : 0] l_x = light[3 * W - 1 -: W], l_y = light[2 * W - 1 -: W], l_z = light[W - 1 : 0];

    wire signed [2 * W + 1 : 0] temp_dot = ((n_x * l_x) + (n_y * l_y) + (n_z * l_z)) >>> B;
    wire signed [2 * W + 1 : 0] dot = temp_dot[2 * W] ? 0 : temp_dot;
    
    wire [3 * W + 1 : 0] temp_int = (dot * intensity) >>> B;
    wire [W - 1 : 0] int_clipped = (temp_int > (1 << B)) ? (1 << B) : (temp_int[3 * W] ? 0 : temp_int[W - 1 : 0]);
    
    wire [2 * W - 1 : 0] light_src = (int_clipped * ((255 << B) - ambient)) >>> B;
    assign brightness = light_src[W - 1 : 0] + ambient;

endmodule