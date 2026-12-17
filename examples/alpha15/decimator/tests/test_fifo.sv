`timescale 1ns/1ps
module test_fifo;
    logic [39:0] data;
    logic valid;
    wire [31:0] result;
    wire out_valid;
    decimator_fifo dut(1'b0, data, valid, result, out_valid);

    task automatic check(input logic [33:0] value, input logic [31:0] expected);
        begin
            // Padding is outside the FIR word and must not affect its sign.
            data = {{6{~value[33]}}, value};
            valid = 1;
            #1;
            if (out_valid !== 1 || result !== expected)
                $fatal(1, "input %h output %h expected %h", value, result, expected);
            valid = 0;
            #1;
            if (out_valid !== 0) $fatal(1, "spurious sample");
        end
    endtask

    initial begin
        check(34'h000000000, 32'h00000000);
        check(34'h07fffffff, 32'h7fffffff);
        check(34'h080000000, 32'h7fffffff);
        check(34'h0ffffffff, 32'h7fffffff);
        check(34'h1ffffffff, 32'h7fffffff);
        check(34'h200000000, 32'h80000000);
        check(34'h300000000, 32'h80000000);
        check(34'h37fffffff, 32'h80000000);
        check(34'h380000000, 32'h80000000);
        check(34'h3ffffffff, 32'hffffffff);
        $display("PASS FIFO");
        $finish;
    end
endmodule
