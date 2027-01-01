`timescale 1ns/1ns

module tb_top;

    `include "rtl/mesh_params.vh"
    reg clk = 0, rst = 1, start = 0;
    always #5 clk = ~clk;

    wire frame_done;
    wire [31:0] cycle_count;

    renderer_top #(
        .NUM_VERTS(NUM_VERTS),
        .NUM_TRIANGLES(NUM_TRIANGLES),
        .TEX_W(TEX_W),
        .TEX_H(TEX_H)
    ) u (
        .clk(clk),
        .rst(rst),
        .start(start),
        .frame_done(frame_done),
        .cycle_count(cycle_count)
    );

    initial begin
        repeat (3) @(negedge clk);
        rst = 0;
        start = 1;
        @(negedge clk);
        start = 0;

        wait (frame_done);
        @(negedge clk);

        $writememh("hex/frame.hex", u.framebuf.mem);
        $display("done in %0d cycles", cycle_count);
        $finish;
    end

endmodule