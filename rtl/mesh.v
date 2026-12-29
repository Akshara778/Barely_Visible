module mesh #(
    parameter VERTS_PATH = "verts.hex",
    parameter TRI_PATH = "triangles.hex",
    parameter NORM_PATH = "normals.hex",
    parameter NUM_VERTS = 2000,
    parameter NUM_TRIANGLES = 4000,
    parameter VERT_WIDTH = 48,
    parameter IDX_WIDTH = 16
) (
    input clk,
    input rst,
    input state,
    output reg [VERT_WIDTH-1:0] v0,
    output reg [VERT_WIDTH-1:0] v1,
    output reg [VERT_WIDTH-1:0] v2,
    output reg [VERT_WIDTH-1:0] n0,
    output reg [VERT_WIDTH-1:0] n1,
    output reg [VERT_WIDTH-1:0] n2,
    output reg done
);

    reg [VERT_WIDTH-1:0] verts [0:NUM_VERTS-1], normals [0:NUM_VERTS-1];
    reg [3*IDX_WIDTH-1:0] triangles [0:NUM_TRIANGLES-1];

    reg prev_state;
    reg [$clog2(NUM_TRIANGLES)-1:0] triangle_index;

    initial begin
        $readmemh(VERTS_PATH, verts);
        $readmemh(TRI_PATH, triangles);
        $readmemh(NORM_PATH, normals);
    end

    always @(posedge clk) begin
        if(rst) begin
            v0 <= 0;
            v1 <= 0;
            v2 <= 0;
            triangle_index <= 0;
            prev_state <= 0;
            done <= 0;
        end
        else begin
            prev_state <= state;
            if(state && !prev_state && !done) begin
                v0 <= verts[triangles[triangle_index][3*IDX_WIDTH-1 -: IDX_WIDTH]];
                v1 <= verts[triangles[triangle_index][2*IDX_WIDTH-1 -: IDX_WIDTH]];
                v2 <= verts[triangles[triangle_index][IDX_WIDTH-1 -: IDX_WIDTH]];
                n0 <= normals[triangles[triangle_index][3*IDX_WIDTH-1 -: IDX_WIDTH]];
                n1 <= normals[triangles[triangle_index][2*IDX_WIDTH-1 -: IDX_WIDTH]];
                n2 <= normals[triangles[triangle_index][IDX_WIDTH-1 -: IDX_WIDTH]];
                done <= (triangle_index == NUM_TRIANGLES - 1);
                triangle_index <= triangle_index + 1;
            end
        end
    end

endmodule