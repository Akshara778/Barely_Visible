module frame_params #(
    parameter A = 24,
    parameter B = 24,
    parameter PARAM_PATH = "params.hex"
) (
    output signed [3 * (A + B) - 1 : 0] v_row1,
    output signed [3 * (A + B) - 1 : 0] v_row2,
    output signed [3 * (A + B) - 1 : 0] v_row3,
    output signed [3 * (A + B) - 1 : 0] t,
    output signed [3 * (A + B) - 1 : 0] n_row1,
    output signed [3 * (A + B) - 1 : 0] n_row2,
    output signed [3 * (A + B) - 1 : 0] n_row3,
    output signed [3 * (A + B) - 1 : 0] light,
    output signed [A + B - 1 : 0] intensity,
    output signed [A + B - 1 : 0] ambient
);

    reg signed [3 * (A + B) - 1 : 0] params [0 : 9];

    initial $readmemh(PARAM_PATH, params);

    assign v_row1 = params[0];
    assign v_row2 = params[1];
    assign v_row3 = params[2];
    assign t = params[3];
    assign n_row1 = params[4];
    assign n_row2 = params[5];
    assign n_row3 = params[6];
    assign light = params[7];
    assign intensity = params[8][A + B - 1 : 0];
    assign ambient = params[9][A + B - 1 : 0];

endmodule