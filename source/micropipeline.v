`timescale 1ns / 1ps
module micropipeline #(
    parameter DATA_WIDTH  = 8,
    parameter NUM_BUFFERS = 0   // Parameter for number of buffers
) (
    input rst_n,
    // Event input channel from previous stage
    input req_pre,
    output ack_pre,
    // Event output channel to next stage
    output req_post,
    input ack_post,
    // Data channel
    input [DATA_WIDTH-1:0] din,
    output reg [DATA_WIDTH-1:0] dout
);

    // 1. PROTECT THE WIRES: This forces Yosys to preserve the nets between buffers
    (* keep = 1 *) wire req_pre_postdelayed;
    (* keep = 1 *) wire [NUM_BUFFERS-1:0] req_pre_d;

    MCEL left (
        .rst_n(rst_n),
        .a(req_pre_postdelayed),
        .b(~req_post),
        .q(ack_pre)
    );

    MCEL right (
        .rst_n(rst_n),
        .a(ack_pre),
        .b(~ack_post),
        .q(req_post)
    );

    // Generate NUM_BUFFERS buffers for req_pre chain
    genvar i;
    generate
        if (NUM_BUFFERS == 0) begin : gen_no_buffers
            assign req_pre_postdelayed = req_pre;
        end else if (NUM_BUFFERS == 1) begin : gen_single_buffer
            // 2. PROTECT THE INSTANCES
            (* keep = 1 *)
            scs130lp_buf_4 buff_req_pre (
                .A(req_pre),
                .X(req_pre_postdelayed)
            );
        end else begin : gen_multiple_buffers
            // First buffer
            (* keep = 1 *)
            scs130lp_buf_4 buff_req_pre1 (
                .A(req_pre),
                .X(req_pre_d[0])
            );

            // Middle buffers (if any)
            for (i = 0; i < (NUM_BUFFERS - 1); i = i + 1) begin : gen_req_buffers
                (* keep = 1 *) scs130lp_buf_4 buff_req_pre_mid (
                    .A(req_pre_d[i]),
                    .X(req_pre_d[i+1])
                );
            end

            // Connect last buffer to output
            assign req_pre_postdelayed = req_pre_d[NUM_BUFFERS-1];
        end
    endgenerate

    // Data handling stage
    always @(negedge rst_n, posedge req_pre_postdelayed) begin
        if (!rst_n) dout <= 0;
        else dout <= din;
    end

endmodule
