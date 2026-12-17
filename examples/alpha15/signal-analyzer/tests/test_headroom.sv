`timescale 1ns/1ps
module test_headroom;
    logic clk = 0, config_valid = 0, valid = 0;
    logic [15:0] rate = 16;
    logic [23:0] data = 0;
    wire config_ready, ready, cic_valid, fir_valid, fir_ready;
    wire signed [31:0] cic_out, fir_out;
    integer samples = 0, fir_samples = 0;
    integer last_cic, last_fir;

    always #5 clk = ~clk;
    system_cic_0 cic(clk, rate, config_valid, config_ready, data, valid, ready, cic_out, cic_valid);

    // Check FIR gain independently to avoid simulating hundreds of CIC periods.
    logic fir_clk = 0;
    always #5 fir_clk = (fir_samples < 100) && ~fir_clk;
    system_fir_0 fir(fir_clk, 1'b1, fir_ready, 32'sd536870912, fir_valid, fir_out);

    always @(posedge clk) begin
        if (cic_valid) begin
            samples++;
            last_cic = cic_out;
        end
    end

    always @(posedge fir_clk) begin
        if (fir_valid) begin
            fir_samples++;
            last_fir = fir_out;
        end
    end

    task automatic check_level(input integer code);
        integer start_count;
        begin
            @(negedge clk);
            start_count = samples;
            data = {4'b0, code[19:0]};
            valid = 1;
            repeat (16 * rate) begin
                do @(posedge clk); while (!ready);
            end
            @(negedge clk);
            valid = 0;
            // Truncating the CIC stages can cost one output LSB.
            if (samples < start_count + 10 || $isunknown(last_cic) ||
                last_cic < code * 4096 - 1 || last_cic > code * 4096 + 1)
                $fatal(1, "rate %d code %d CIC %d", rate, code, last_cic);
            $display("rate %d code %d CIC %d", rate, code, last_cic);
        end
    endtask

    task automatic check_rate(input logic [15:0] decimation);
        begin
            @(negedge clk);
            rate = decimation;
            config_valid = 1;
            do @(posedge clk); while (!config_ready);
            @(negedge clk);
            config_valid = 0;
            repeat (10) @(negedge clk);
            check_level(65536);
            check_level(200000);
            check_level(-200000);
            check_level(262142);
            check_level(-262144);
        end
    endtask

    initial begin
        repeat (12) @(negedge clk);
        check_rate(16);
        check_rate(256);
        // Allow for FIR coefficient quantization around a gain of 1/4.
        if (fir_samples < 80 || $isunknown(last_fir) ||
            last_fir < 134217720 || last_fir > 134217736)
            $fatal(1, "FIR gain mismatch %d", last_fir);
        $display("PASS analyzer headroom");
        $finish;
    end

    initial #3000000 $fatal(1, "Timeout");
endmodule
