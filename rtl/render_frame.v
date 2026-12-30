module render_frame #(
    parameter SIZE = 512
) (
    input clk,
    input rst,
    input start,
    input tri_valid,
    input rast_done,
    input all_done,
    output clearing,
    output fetch,
    output rast_start,
    output reg frame_done,
    output reg [31 : 0] cycle_count,
    output reg [2 * $clog2(SIZE) - 1 : 0] clear_addr
);

    reg [3 : 0] state;

    assign clearing = (state == 1);
    assign fetch = (state == 2);
    assign rast_start = (state == 6);

    always @(posedge clk) begin
        if(rst) begin
            state <= 0;
            clear_addr <= 0;
            cycle_count <= 0;
            frame_done <= 0;
        end
        else begin
            frame_done <= (state == 9);
            if(state != 0) cycle_count <= cycle_count + 1;
            case(state)
                0 : begin //wait for start signal
                    if(start) begin
                        state <= 1;
                        cycle_count <= 0;
                        clear_addr <= 0;
                    end
                end
                1 : begin //clear framebuf and zbuf
                    if(clear_addr == SIZE * SIZE - 1) state <= 2;
                    else clear_addr <= clear_addr + 1;
                end
                2 : state <= 3; //fetch a triangle from mesh
                3 : state <= 4; //vertex transformations
                4 : state <= 5; //projection onto 2d screen
                5 : state <= tri_valid ? 6 : 8; //check if it is a valid triangle to render
                6 : state <= 7; //start rasterization
                7 : state <= rast_done ? 8 : 7; //wait for rasterization of the triangle to finish
                8 : state <= all_done ? 9 : 2; //check if all valid triangles have been rendered
                9 : state <= 0; //frame rendering done, reset for next frame
                default : state <= 0;
            endcase
        end
    end

endmodule