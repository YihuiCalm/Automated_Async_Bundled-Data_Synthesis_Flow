`timescale 1ns / 1ps

module tb_counter_async_10stage;

    reg rst_n = 0;
    reg req_in = 0;
    wire ack_in;
    wire req_out;
    reg ack_out = 0;
    reg [7:0] count_in = 0;
    wire [7:0] count_out;

    counter_async_10stage DUT_counter (
        .rst_n(rst_n),
        .req_in(req_in),
        .ack_in(ack_in),
        .req_out(req_out),
        .ack_out(ack_out),
        .count_in(count_in),
        .count_out(count_out)
    );

    initial begin
        $dumpfile("waveform/tb_counter_async_10stage.vcd");
        $dumpvars;
        $recordfile("waveform/tb_counter_async_10stage.trn");
        $recordvars();
    end

    initial begin
        $sdf_annotate("../result/synth_counter_opt.sdf", DUT_counter);
    end

    integer i;
    initial begin
        $display("Starting async counter test...");
        #10 rst_n = 1;
        #10;
        for (i = 0; i < 10; i = i + 1) begin
            count_in = i;
            #1 req_in = 1;
            $display("Cycle %0d: req_in sent with value %0d at time %0t", i, count_in, $time);
            wait (ack_in == 1);
            #1 req_in = 0;
            wait (ack_in == 0);
            $display("Cycle %0d: ack_in received at time %0t", i, $time);
        end
        $display("Test completed");
    end

    always @(*) begin
        if (req_out) begin
            $display("Event on req_out at time %0t received with value %0d", $time, count_out);
            #1;
            ack_out = 1;
            wait (req_out == 0);
            #1 ack_out = 0;
        end
    end

endmodule
