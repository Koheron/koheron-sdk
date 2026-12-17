`timescale 1 ns / 1 ps

// The FIR produces a signed 34-bit result on a byte-padded AXI stream.
// Clamp overshoot before narrowing to the existing signed 32-bit FIFO.
module decimator_fifo (
    (* X_INTERFACE_PARAMETER = "ASSOCIATED_BUSIF s_axis:m_axis" *)
    input wire aclk,
    input wire [39:0] s_axis_tdata,
    input wire s_axis_tvalid,
    output wire [31:0] m_axis_tdata,
    output wire m_axis_tvalid
);
    assign m_axis_tvalid = s_axis_tvalid;
    assign m_axis_tdata = s_axis_tdata[33:31] == {3{s_axis_tdata[31]}} ? s_axis_tdata[31:0] :
                          s_axis_tdata[33] ? 32'h80000000 : 32'h7fffffff;
endmodule
