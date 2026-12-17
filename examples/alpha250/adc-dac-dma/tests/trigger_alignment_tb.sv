`timescale 1ns/1ps

// Timestamp narrow samples before the instrument's generated width converter.
// A packetizer-only test cannot see pre-trigger samples in a partial word.
module trigger_alignment_tb;
    parameter integer SAMPLE_BITS = 16;
    parameter integer SAMPLE_PERIOD = 1;
    localparam integer LANES = 64 / SAMPLE_BITS;
    localparam integer WORD_PERIOD = LANES * SAMPLE_PERIOD;
    reg clk = 0, resetn = 0, trig = 0;
    always #2 clk = ~clk;
    integer tick = 0, received = 0, expected = -1;
    wire active, adc_ready, packed_valid, packed_ready, capture_valid, capture_last;
    wire [63:0] packed_adc, capture;
    wire [7:0] capture_keep;
    wire sample_valid = tick % SAMPLE_PERIOD == 0;

    system_axis_dwidth_converter_0_0 pack_adc (
        .aclk(clk), .aresetn(resetn),
        .s_axis_tvalid(active && sample_valid), .s_axis_tready(adc_ready),
        .s_axis_tdata(tick[SAMPLE_BITS-1:0]), .m_axis_tdata(packed_adc),
        .m_axis_tvalid(packed_valid), .m_axis_tready(packed_ready)
    );

    axis_packetizer #(.PKT_LENGTH(4)) packetizer (
        .aclk(clk), .aresetn(resetn), .trig(trig), .pkt_count(32'd2),
        .capture_active(active),
        .s_axis_tvalid(packed_valid), .s_axis_tready(packed_ready),
        .s_axis_tdata(packed_adc), .m_axis_tready(1'b1),
        .m_axis_tvalid(capture_valid), .m_axis_tdata(capture),
        .m_axis_tkeep(capture_keep), .m_axis_tlast(capture_last)
    );

    always @(posedge clk) begin
        tick <= tick + 1;
        if (!resetn) begin
            received = 0;
            expected = -1;
        end else begin
            if (trig)
                expected = (tick / SAMPLE_PERIOD + 1) * SAMPLE_PERIOD;
            if (active && sample_valid && !adc_ready)
                $fatal(1, "ADC stalled at tick %0d", tick);
            if (capture_valid) begin
                if (expected < 0) $fatal(1, "Capture before trigger");
                if (capture_keep !== 8'hff) $fatal(1, "Incomplete ADC word");
                for (int lane = 0; lane < LANES; lane++) begin
                    if (capture[SAMPLE_BITS*lane +: SAMPLE_BITS] !== expected[SAMPLE_BITS-1:0])
                        $fatal(1, "Expected tick %0d at word %0d lane %0d", expected, received, lane);
                    expected = expected + SAMPLE_PERIOD;
                end
                if (capture_last !== (received % 4 == 3))
                    $fatal(1, "Wrong packet boundary");
                received = received + 1;
            end
        end
    end

    initial begin
        #200;
        for (int phase = 0; phase < WORD_PERIOD; phase++) begin
            @(negedge clk);
            resetn = 0;
            repeat (12) @(negedge clk);
            while (tick % WORD_PERIOD != 0) @(negedge clk);
            resetn = 1;
            repeat (3 * WORD_PERIOD + phase) @(negedge clk);
            trig = 1;
            @(negedge clk);
            trig = 0;
            repeat (10 * WORD_PERIOD + 16) @(negedge clk);
            if (received != 8 || active !== 0)
                $fatal(1, "Expected two completed packets, received %0d words", received);
        end
        $display("PASS: first post-trigger sample and both packets across %0d trigger phases", WORD_PERIOD);
        $finish;
    end
endmodule
