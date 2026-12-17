NAME := dma-sg
VERSION := 0.0.0

BOARD_PATH := $(SDK_PATH)/boards/red-pitaya/stemlab-125-14
OVERRIDE_DTSI := $(SDK_PATH)/fpga/axi_dma_mmio.dtsi

MEMORY_YML = $(PROJECT_PATH)/memory.yml

XDC += $(PROJECT_PATH)/constraints.xdc

SERVERLESS_CPP_SRCS := $(PROJECT_PATH)/main.cpp
SERVER_MK = $(SDK_PATH)/server/serverless.mk

WEB_FILES += $(SDK_PATH)/web/index.html