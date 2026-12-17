NAME := adc-dac-bram
VERSION := 0.2.2
ENFORCE_TIMING := 1

BOARD_PATH := $(SDK_PATH)/boards/alpha250

FPGA_LIB_TCL = $(FPGA_TCL_BRAM)

MEMORY_YML = $(PROJECT_PATH)/memory.yml

XDC += $(SDK_PATH)/boards/alpha250/config/ports.xdc

include $(SDK_PATH)/boards/alpha250/cores/cores.mk
CORES += $(SDK_PATH)/fpga/cores/address_counter_v1_0

include $(SDK_PATH)/boards/alpha250/drivers/drivers.mk
DRIVERS += $(PROJECT_PATH)/adc_dac_bram.hpp

WEB_FILES += $(SDK_PATH)/web/index.html
