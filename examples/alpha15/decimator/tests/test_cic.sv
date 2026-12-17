`timescale 1ns/1ps
module test_cic;
    logic clk = 0, valid = 0;
    logic [23:0] data = 0;
    wire ready, out_valid;
    wire [39:0] result;
    integer samples = 0;
    logic signed [33:0] last;
    always #5 clk = ~clk;
    system_cic_0 cic(clk, data, valid, ready, result, out_valid);
    always @(posedge clk) if (out_valid) begin
        samples++;
        last = result[33:0];
    end

    task automatic level(input integer code);
        integer start_count;
        longint expected;
        begin
            @(negedge clk);
            data = {4'b0, code[19:0]};
            valid = 1;
            start_count = samples;
            repeat (9 * 2048) do @(posedge clk); while (!ready);
            @(negedge clk);
            valid = 0;
            expected = code * 64'sd16384;
            $display("code %d output %d expected %d", code, last, expected);
            if (samples < start_count + 7 || $isunknown(last) ||
                last < expected - 1 || last > expected + 1)
                $fatal(1, "CIC sign or gain mismatch");
        end
    endtask
    initial begin
        repeat (12) @(negedge clk);
        level(200000);
        level(-200000);
        level(-65536);
        level(262142);
        level(-262144);
        $display("PASS CIC");
        $finish;
    end
    // Five levels, nine CIC periods each, eleven clocks per input plus margin.
    initial begin
        repeat (5 * 9 * 2048 * 12) @(posedge clk);
        $fatal(1, "Timeout");
    end
endmodule
