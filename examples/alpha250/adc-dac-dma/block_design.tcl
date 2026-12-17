source $board_path/starting_point.tcl

# A small dual-clock FIFO moves DAC samples into the DAC clock domain.
# SelectIO then receives a full cycle; no intermediate phase clock is needed.
set_property XPM_LIBRARIES {XPM_CDC XPM_MEMORY XPM_FIFO} [current_project]
set dma_bd_instance [current_bd_instance .]
current_bd_instance adc_dac
create_bd_pin -dir I dac_buffer_reset
for {set i 0} {$i < 2} {incr i} {
  set dac_data_pin [get_bd_pins selectio_dac$i/data_out_from_device]
  disconnect_bd_net [get_bd_nets -of_objects $dac_data_pin] $dac_data_pin
  delete_bd_objs [get_bd_cells Q_d2_noce_dac$i]
}
# This instrument broadcasts one waveform to both DACs. Share the clock
# crossing so both output registers consume exactly the same sample.
cell koheron:user:dac_output_buffer:1.0 dac_output_buffer {} {
  adc_clk mmcm/clk_out1
  reset dac_buffer_reset
  dac_clk mmcm/clk_out2
  din dac0
  dout0 selectio_dac0/data_out_from_device
  dout1 selectio_dac1/data_out_from_device
}
current_bd_instance $dma_bd_instance

##################################################
# DMA
##################################################
#

# Configure Zynq Processing System
set_cell_props ps_0 {
  PCW_USE_S_AXI_HP0 1
  PCW_S_AXI_HP0_DATA_WIDTH 64
  PCW_USE_S_AXI_HP2 1
  PCW_S_AXI_HP2_DATA_WIDTH 64
  PCW_USE_HIGH_OCM 1
  PCW_USE_S_AXI_GP0 1
}

connect_pins ps_0/S_AXI_GP0_ACLK ps_0/FCLK_CLK0
connect_pins ps_0/S_AXI_HP0_ACLK ps_0/FCLK_CLK0
connect_pins ps_0/S_AXI_HP2_ACLK ps_0/FCLK_CLK0

# Each DMA address space has a single destination. Keep the 32-bit SG path
# separate from the 64-bit sample paths instead of widening all traffic through
# a shared crossbar. Register both sides of SG to break PS backpressure paths.
foreach {name destination} {
  dma_sg_interconnect S_AXI_GP0
  dma_mm2s_interconnect S_AXI_HP0
  dma_s2mm_interconnect S_AXI_HP2
} {
  cell xilinx.com:ip:axi_interconnect:2.1 $name {
    NUM_SI 1
    NUM_MI 1
    S00_HAS_REGSLICE 1
    M00_HAS_REGSLICE 1
  } {
    ACLK ps_0/FCLK_CLK0
    ARESETN proc_sys_reset_0/interconnect_aresetn
    S00_ACLK ps_0/FCLK_CLK0
    S00_ARESETN proc_sys_reset_0/peripheral_aresetn
    M00_ACLK ps_0/FCLK_CLK0
    M00_ARESETN proc_sys_reset_0/peripheral_aresetn
    M00_AXI ps_0/$destination
  }
}

# ADC Streaming (S2MM)

cell koheron:user:bus_multiplexer:1.0 adc_mux {
  WIDTH 16
} {
  din0 adc_dac/adc0
  din1 adc_dac/adc1
  sel [get_slice_pin [ctl_pin channel_select] 0 0]
}

cell koheron:user:reset_pulser:1.0 acq_reset_pulser {
  RESET_LEN 8
} {
  clk adc_dac/adc_clk
  global_aresetn rst_adc_clk/peripheral_aresetn
  pulse_req [ctl_pin reset]
}

connect_pins adc_dac/dac_buffer_reset [get_not_pin acq_reset_pulser/local_aresetn]

cell xilinx.com:ip:axis_dwidth_converter:1.1 axis_dwidth_converter_0 {
  S_TDATA_NUM_BYTES 2
  M_TDATA_NUM_BYTES 8
} {
  aclk adc_dac/adc_clk
  aresetn acq_reset_pulser/local_aresetn
  s_axis_tdata adc_mux/dout
}

cell koheron:user:axis_packetizer:1.0 axis_packetizer_0 {
  TDATA_WIDTH 64
  PKT_LENGTH [expr 32 * 1024]
} {
  aclk adc_dac/adc_clk
  aresetn acq_reset_pulser/local_aresetn
  S_AXIS axis_dwidth_converter_0/M_AXIS
  capture_active axis_dwidth_converter_0/s_axis_tvalid
  trig [ctl_pin trig]
  pkt_count [ctl_pin pkt_count]
}

cell xilinx.com:ip:axis_clock_converter:1.1 axis_clock_converter_0 {
  TDATA_NUM_BYTES 8
} {
  s_axis_aclk adc_dac/adc_clk
  s_axis_aresetn acq_reset_pulser/local_aresetn
  m_axis_aclk ps_0/FCLK_CLK0
  m_axis_aresetn proc_sys_reset_0/peripheral_aresetn
  S_AXIS axis_packetizer_0/M_AXIS
}

# DMA

cell xilinx.com:ip:axi_dma:7.1 axi_dma_0 {
  c_include_sg 1
  c_sg_include_stscntrl_strm 0
  c_sg_length_width 20
  c_s2mm_burst_size 16
  c_m_axi_s2mm_data_width 64
  c_m_axi_mm2s_data_width 64
  c_m_axis_mm2s_tdata_width 64
  c_mm2s_burst_size 16
} {
  S_AXI_LITE axi_mem_intercon_0/M[add_master_interface]_AXI
  s_axi_lite_aclk ps_0/FCLK_CLK0
  M_AXI_SG dma_sg_interconnect/S00_AXI
  m_axi_sg_aclk ps_0/FCLK_CLK0
  M_AXI_MM2S dma_mm2s_interconnect/S00_AXI
  m_axi_mm2s_aclk ps_0/FCLK_CLK0
  M_AXI_S2MM dma_s2mm_interconnect/S00_AXI
  m_axi_s2mm_aclk ps_0/FCLK_CLK0
  S_AXIS_S2MM axis_clock_converter_0/M_AXIS
  axi_resetn proc_sys_reset_0/peripheral_aresetn
  mm2s_introut [get_interrupt_pin]
  s2mm_introut [get_interrupt_pin]
}

# DAC Streaming (MM2S)

cell xilinx.com:ip:axis_clock_converter:1.1 axis_clock_converter_1 {
  TDATA_NUM_BYTES 8
} {
  S_AXIS axi_dma_0/M_AXIS_MM2S
  s_axis_aclk ps_0/FCLK_CLK0
  s_axis_aresetn proc_sys_reset_0/peripheral_aresetn
  m_axis_aclk adc_dac/adc_clk
  m_axis_aresetn acq_reset_pulser/local_aresetn
}

cell xilinx.com:ip:axis_data_fifo:2.0 axis_data_fifo_1 {
  FIFO_DEPTH 512
} {
  S_AXIS axis_clock_converter_1/M_AXIS
  s_axis_aclk adc_dac/adc_clk
  s_axis_aresetn acq_reset_pulser/local_aresetn
}


cell koheron:user:axis_trig_gate:1.0 axis_trig_gate_0 {
  TDATA_WIDTH 64
} {
  aclk adc_dac/adc_clk
  aresetn acq_reset_pulser/local_aresetn
  trig [ctl_pin trig]
  S_AXIS axis_data_fifo_1/M_AXIS
}

cell xilinx.com:ip:axis_dwidth_converter:1.1 axis_dwidth_converter_1 {
  S_TDATA_NUM_BYTES 8
  M_TDATA_NUM_BYTES 2
} {
  aclk adc_dac/adc_clk
  aresetn rst_adc_clk/peripheral_aresetn
  S_AXIS axis_trig_gate_0/M_AXIS
  m_axis_tvalid axis_dwidth_converter_1/m_axis_tready
}

connect_pins adc_dac/dac0 axis_dwidth_converter_1/m_axis_tdata
connect_pins adc_dac/dac1 axis_dwidth_converter_1/m_axis_tdata

# DMA AXI Lite
assign_bd_address [get_bd_addr_segs {axi_dma_0/S_AXI_LITE/Reg }]
set_property range [get_memory_range dma] [get_bd_addr_segs {ps_0/Data/SEG_axi_dma_0_Reg}]
set_property offset [get_memory_offset dma] [get_bd_addr_segs {ps_0/Data/SEG_axi_dma_0_Reg}]

# Scatter Gather interface in On Chip Memory
assign_bd_address [get_bd_addr_segs {ps_0/S_AXI_GP0/GP0_HIGH_OCM }]
set_property range 64K [get_bd_addr_segs {axi_dma_0/Data_SG/SEG_ps_0_GP0_HIGH_OCM}]
set_property offset [get_memory_offset ocm_mm2s] [get_bd_addr_segs {axi_dma_0/Data_SG/SEG_ps_0_GP0_HIGH_OCM}]

# MM2S on HP0
assign_bd_address [get_bd_addr_segs {ps_0/S_AXI_HP0/HP0_DDR_LOWOCM }]
set_property range [get_memory_range ram_mm2s] [get_bd_addr_segs {axi_dma_0/Data_MM2S/SEG_ps_0_HP0_DDR_LOWOCM}]
set_property offset [get_memory_offset ram_mm2s] [get_bd_addr_segs {axi_dma_0/Data_MM2S/SEG_ps_0_HP0_DDR_LOWOCM}]

# S2MM on HP2
assign_bd_address [get_bd_addr_segs {ps_0/S_AXI_HP2/HP2_DDR_LOWOCM }]
assign_bd_address -target_address_space /axi_dma_0/Data_S2MM [get_bd_addr_segs ps_0/S_AXI_HP2/HP2_DDR_LOWOCM] -force
set_property range [get_memory_range ram_s2mm] [get_bd_addr_segs {axi_dma_0/Data_S2MM/SEG_ps_0_HP2_DDR_LOWOCM}]
set_property offset [get_memory_offset ram_s2mm] [get_bd_addr_segs {axi_dma_0/Data_S2MM/SEG_ps_0_HP2_DDR_LOWOCM}]

# Hack to change the 32 bit auto width in AXI_DMA S_AXI_S2MM
validate_bd_design
