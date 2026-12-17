NAME := adc-dac-bram
VERSION := 0.2.0
ENFORCE_TIMING := 1

BOARD_PATH := $(SDK_PATH)/boards/alpha15

FPGA_LIB_TCL = $(FPGA_TCL_BRAM)
FPGA_IMPL_TCL = $(FPGA_TCL_HOLD_FIX)

MEMORY_YML = $(PROJECT_PATH)/memory.yml

XDC += $(SDK_PATH)/boards/alpha15/config/ports.xdc

include $(SDK_PATH)/boards/alpha15/cores/cores.mk
CORES += $(SDK_PATH)/examples/alpha250/adc-dac-bram/address_counter_v1_0

include $(SDK_PATH)/boards/alpha15/drivers/drivers.mk
DRIVERS += $(PROJECT_PATH)/adc_dac_bram.hpp

WEB_FILES += $(SDK_PATH)/web/index.html
