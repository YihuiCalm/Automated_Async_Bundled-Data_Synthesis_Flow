`timescale 1ns / 1ps

module counter_async_10stage #(
    parameter BIT_WIDTH = 8
) (
    input rst_n,
    // Event input channel
    input  req_in,
    output ack_in,
    input [BIT_WIDTH-1:0] count_in,
    // Event output channel
    output req_out,
    input  ack_out,
    // Count output
    output [BIT_WIDTH-1:0] count_out
);

    // Intermediate signals between micropipelines
    wire [9:0] req_mid, ack_mid;
    wire [BIT_WIDTH-1:0] count_mid [17:0];

    // Counter as combinational logic between stages (multiply by 7)
    assign count_mid[1] = count_mid[0] * 7;
    assign count_mid[3] = count_mid[2] * 7;
    assign count_mid[5] = count_mid[4] * 7;
    assign count_mid[7] = count_mid[6] * 7;
    assign count_mid[9] = count_mid[8] * 7;
    assign count_mid[11] = count_mid[10] * 7;
    assign count_mid[13] = count_mid[12] * 7;
    assign count_mid[15] = count_mid[14] * 7;
    assign count_mid[17] = count_mid[16] * 7;

    // Micropipeline stage 1
    micropipeline #(
        .DATA_WIDTH(BIT_WIDTH),
        .NUM_BUFFERS(0)
    ) mp_stage1 (
        .rst_n(rst_n),
        .req_pre(req_in),
        .ack_pre(ack_in),
        .req_post(req_mid[0]),
        .ack_post(ack_mid[0]),
        .din(count_in),
        .dout(count_mid[0])
    );

    // Micropipeline stage 2
    micropipeline #(
        .DATA_WIDTH(BIT_WIDTH),
        .NUM_BUFFERS(26)
    ) mp_stage2 (
        .rst_n(rst_n),
        .req_pre(req_mid[0]),
        .ack_pre(ack_mid[0]),
        .req_post(req_mid[1]),
        .ack_post(ack_mid[1]),
        .din(count_mid[1]),
        .dout(count_mid[2])
    );

    // Micropipeline stage 3
    micropipeline #(
        .DATA_WIDTH(BIT_WIDTH),
        .NUM_BUFFERS(26)
    ) mp_stage3 (
        .rst_n(rst_n),
        .req_pre(req_mid[1]),
        .ack_pre(ack_mid[1]),
        .req_post(req_mid[2]),
        .ack_post(ack_mid[2]),
        .din(count_mid[3]),
        .dout(count_mid[4])
    );

    // Micropipeline stage 4
    micropipeline #(
        .DATA_WIDTH(BIT_WIDTH),
        .NUM_BUFFERS(26)
    ) mp_stage4 (
        .rst_n(rst_n),
        .req_pre(req_mid[2]),
        .ack_pre(ack_mid[2]),
        .req_post(req_mid[3]),
        .ack_post(ack_mid[3]),
        .din(count_mid[5]),
        .dout(count_mid[6])
    );

    // Micropipeline stage 5
    micropipeline #(
        .DATA_WIDTH(BIT_WIDTH),
        .NUM_BUFFERS(26)
    ) mp_stage5 (
        .rst_n(rst_n),
        .req_pre(req_mid[3]),
        .ack_pre(ack_mid[3]),
        .req_post(req_mid[4]),
        .ack_post(ack_mid[4]),
        .din(count_mid[7]),
        .dout(count_mid[8])
    );

    // Micropipeline stage 6
    micropipeline #(
        .DATA_WIDTH(BIT_WIDTH),
        .NUM_BUFFERS(26)
    ) mp_stage6 (
        .rst_n(rst_n),
        .req_pre(req_mid[4]),
        .ack_pre(ack_mid[4]),
        .req_post(req_mid[5]),
        .ack_post(ack_mid[5]),
        .din(count_mid[9]),
        .dout(count_mid[10])
    );

    // Micropipeline stage 7
    micropipeline #(
        .DATA_WIDTH(BIT_WIDTH),
        .NUM_BUFFERS(26)
    ) mp_stage7 (
        .rst_n(rst_n),
        .req_pre(req_mid[5]),
        .ack_pre(ack_mid[5]),
        .req_post(req_mid[6]),
        .ack_post(ack_mid[6]),
        .din(count_mid[11]),
        .dout(count_mid[12])
    );

    // Micropipeline stage 8
    micropipeline #(
        .DATA_WIDTH(BIT_WIDTH),
        .NUM_BUFFERS(26)
    ) mp_stage8 (
        .rst_n(rst_n),
        .req_pre(req_mid[6]),
        .ack_pre(ack_mid[6]),
        .req_post(req_mid[7]),
        .ack_post(ack_mid[7]),
        .din(count_mid[13]),
        .dout(count_mid[14])
    );

    // Micropipeline stage 9
    micropipeline #(
        .DATA_WIDTH(BIT_WIDTH),
        .NUM_BUFFERS(26)
    ) mp_stage9 (
        .rst_n(rst_n),
        .req_pre(req_mid[7]),
        .ack_pre(ack_mid[7]),
        .req_post(req_mid[8]),
        .ack_post(ack_mid[8]),
        .din(count_mid[15]),
        .dout(count_mid[16])
    );

    // Micropipeline stage 10
    micropipeline #(
        .DATA_WIDTH(BIT_WIDTH),
        .NUM_BUFFERS(28)
    ) mp_stage10 (
        .rst_n(rst_n),
        .req_pre(req_mid[8]),
        .ack_pre(ack_mid[8]),
        .req_post(req_out),
        .ack_post(ack_out),
        .din(count_mid[17]),
        .dout(count_out)
    );


endmodule
