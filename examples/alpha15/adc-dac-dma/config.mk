NAME := adc-dac-dma
VERSION := 0.2.1
ENFORCE_TIMING := 1

BOARD_PATH := $(SDK_PATH)/boards/alpha15
OVERRIDE_DTSI := $(SDK_PATH)/fpga/axi_dma_mmio.dtsi

FPGA_LIB_TCL = $(FPGA_TCL_BASE)
FPGA_IMPL_TCL = $(FPGA_TCL_HOLD_FIX)

MEMORY_YML = $(PROJECT_PATH)/memory.yml

XDC += $(SDK_PATH)/boards/alpha15/config/ports.xdc

include $(SDK_PATH)/boards/alpha15/cores/cores.mk
CORES += $(SDK_PATH)/fpga/cores/latched_mux_v1_0
CORES += $(SDK_PATH)/fpga/cores/comparator_v1_0
CORES += $(SDK_PATH)/examples/alpha250/adc-dac-dma/axis_packetizer_v1_0
CORES += $(SDK_PATH)/examples/alpha250/adc-dac-dma/reset_pulser_v1_0
CORES += $(SDK_PATH)/fpga/cores/bus_multiplexer_v1_0

include $(SDK_PATH)/boards/alpha15/drivers/drivers.mk
DRIVERS += $(PROJECT_PATH)/adc-dac-dma.hpp

WEB_FILES += $(SDK_PATH)/web/index.html
