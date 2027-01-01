module mesh #(
    parameter VERTS_PATH = "verts.hex",
    parameter TRI_PATH = "triangles.hex",
    parameter NORM_PATH = "normals.hex",
    parameter UV_PATH = "uvs.hex",
    parameter A = 24,
    parameter B = 24,
    parameter NUM_VERTS = 2000,
    parameter NUM_TRIANGLES = 4000
) (
    input clk,
    input rst,
    input fetch,
    output reg signed [3 * (A + B) - 1 : 0] v0,
    output reg signed [3 * (A + B) - 1 : 0] v1,
    output reg signed [3 * (A + B) - 1 : 0] v2,
    output reg signed [3 * (A + B) - 1 : 0] n0,
    output reg signed [3 * (A + B) - 1 : 0] n1,
    output reg signed [3 * (A + B) - 1 : 0] n2,
    output reg signed [2 * (A + B) - 1 : 0] uv0,
    output reg signed [2 * (A + B) - 1 : 0] uv1,
    output reg signed [2 * (A + B) - 1 : 0] uv2,
    output reg all_done
);

    localparam W = A + B;
    localparam IDX_WIDTH = $clog2(NUM_VERTS);

    reg signed [3 * W - 1 : 0] verts [0 : NUM_VERTS - 1], normals [0 : NUM_VERTS - 1];
    reg [3 * IDX_WIDTH - 1 : 0] triangles [0 : NUM_TRIANGLES - 1];
    reg [$clog2(NUM_TRIANGLES) - 1 : 0] triangle_index;
    reg signed [6 * W - 1 : 0] uvs [0 : NUM_TRIANGLES - 1];

    wire on_last = triangle_index == (NUM_TRIANGLES - 1);

    initial begin
        $readmemh(VERTS_PATH, verts);
        $readmemh(TRI_PATH, triangles);
        $readmemh(NORM_PATH, normals);
        $readmemh(UV_PATH, uvs);
    end

    always @(posedge clk) begin
        if(rst) begin
            v0 <= 0;
            v1 <= 0;
            v2 <= 0;
            n0 <= 0;
            n1 <= 0;
            n2 <= 0;
            uv0 <= 0;
            uv1 <= 0;
            uv2 <= 0;
            triangle_index <= 0;
            all_done <= 0;
        end
        else begin
            if(fetch) begin //look up the vertices and normals for the current triangle
                v0 <= verts[triangles[triangle_index][3 * IDX_WIDTH - 1 -: IDX_WIDTH]];
                v1 <= verts[triangles[triangle_index][2 * IDX_WIDTH - 1 -: IDX_WIDTH]];
                v2 <= verts[triangles[triangle_index][IDX_WIDTH - 1 : 0]];
                n0 <= normals[triangles[triangle_index][3 * IDX_WIDTH - 1 -: IDX_WIDTH]];
                n1 <= normals[triangles[triangle_index][2 * IDX_WIDTH - 1 -: IDX_WIDTH]];
                n2 <= normals[triangles[triangle_index][IDX_WIDTH - 1 : 0]];
                {uv0, uv1, uv2} <= uvs[triangle_index];
                all_done <= on_last;
                triangle_index <= on_last ? 0 : triangle_index + 1;
            end
        end
    end

endmodule