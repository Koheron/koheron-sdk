	# http://clarkgrubb.com/makefile-style-guide
SHELL := bash
.SHELLFLAGS := -eu -o pipefail -c
.DEFAULT_GOAL := all
# Cleaner logs when running -j
MAKEFLAGS += --output-sync=target
#MAKEFLAGS += --shuffle

.DELETE_ON_ERROR:
.SUFFIXES:
PYTHONPATH :=
export PYTHONPATH
MATLABPATH :=
export MATLABPATH

GREEN := \033[1;32m
RED := \033[1;31m
RESET := \033[0m

fail = $(error $(RED)[ERROR] $(1)$(RESET))

ok = @printf '%b\n' '$(GREEN)[$(1)] OK$(RESET)'

%/:
	mkdir -p $@

SDK_PATH ?= .
MODE ?= development
SDK_FULL_PATH = $(realpath $(SDK_PATH))
# Ensure every recipe prints a colorized error message when a shell command fails.
MAKE_BASH_ENV := $(SDK_FULL_PATH)/.make-bash-env
export BASH_ENV := $(MAKE_BASH_ENV)
HOST ?= 192.168.1.100
TMP ?= tmp
FORMAT ?= text
TARGET ?= all
TIMEOUT ?= $(if $(filter deploy,$(MAKECMDGOALS)),120,10)
LOG_LIMIT ?= 100

PYTHON_VERSION := 3
KOHERON_VERSION := 1.0
VIVADO_VERSION := 2026.2
XILINX_ROOT ?= /tools/Xilinx
VIVADO_PATH := $(XILINX_ROOT)/$(VIVADO_VERSION)/Vivado
VITIS_PATH := $(XILINX_ROOT)/$(VIVADO_VERSION)/Vitis
VENV := .venv
PIP ?= $(VENV)/bin/pip
PYTHON_REQUIREMENTS_STAMP := $(VENV)/.requirements.stamp
KOHERON_PYTHON_STAMP := $(VENV)/.koheron-python.stamp
# Keep the SDK error trap out of vendor launchers that probe optional paths.
VIVADO_MAJOR_VER = $(shell echo $(VIVADO_VERSION) | cut -d. -f1)
ifeq ($(shell test $(VIVADO_MAJOR_VER) -ge 2024 && echo "true"),true)
    # Vitis 2024+ - Use xsdb (XSCT deprecated)
    HSI := source $(VIVADO_PATH)/settings64.sh && env -u BASH_ENV xsdb
else
    # Legacy versions (2023.2 and earlier) - Use classic xsct
    HSI := source $(VIVADO_PATH)/settings64.sh && env -u BASH_ENV xsct
endif
BOOTGEN := source $(VIVADO_PATH)/settings64.sh && env -u BASH_ENV bootgen
GCC_VERSION := 15
DOCKER_UBUNTU_VERSION ?= 26.04
DOCKER_IMAGE ?= cross-armhf:$(DOCKER_UBUNTU_VERSION)

DOCKER_PATH := $(SDK_PATH)/docker
OS_PATH := $(SDK_PATH)/os
FPGA_PATH := $(SDK_PATH)/fpga
SERVER_PATH := $(SDK_PATH)/server
WEB_PATH := $(SDK_PATH)/web
HOST_PYTHON ?= $(if $(wildcard $(VENV)/bin/python3),$(VENV)/bin/python3,python3)
include $(SDK_PATH)/make/dependencies.mk

CFG_OPTIONAL_GOALS := help doctor check status logs list examples clean_all setup python_requirements koheron_python $(PYTHON_REQUIREMENTS_STAMP) $(KOHERON_PYTHON_STAMP)

ifneq ($(MAKECMDGOALS),)
# validate and copy read CFG without including the full build graph.
CFG_REQUIRED_GOALS := $(filter-out $(CFG_OPTIONAL_GOALS) validate copy,$(MAKECMDGOALS))
else
CFG_REQUIRED_GOALS := all
endif
ifneq ($(strip $(CFG)),)
CFG_REQUIRED_GOALS += $(filter doctor check,$(MAKECMDGOALS))
endif

.PHONY: FORCE
FORCE:

.PHONY: help
help:
	@echo ' - all          : (Default goal) build the instrument: fpga, server and web'
	@echo ' - run          : Run the instrument'
	@echo ' - deploy       : Build, upload and wait for readiness, then return (TIMEOUT=120)'
	@echo ' - status       : Read board and instrument status (HOST=..., TIMEOUT=10)'
	@echo ' - logs         : Read recent server logs (LOG_LIMIT=100, TIMEOUT=10)'
	@echo ' - info         : Resolved CFG, board, toolchains and artifact paths; FORMAT=json supported'
	@echo ' - check        : Validate CFG (or all examples) and run local host regressions'
	@echo ' - fpga         : Build the FPGA bitstream'
	@echo '                  FPGA_SYNTH_MODE=ip enables experimental per-IP synthesis caching'
	@echo ' - timing       : Check routed FPGA timing (fails on violations)'
	@echo '                  Set ENFORCE_TIMING := 1 in an example config.mk to enforce during builds'
	@echo ' - server       : Build the server'
	@echo ' - web          : Build the web interface'
	@echo ' - os           : Build boot files, the default instrument, management API and dashboard'
	@echo ' - base-rootfs  : Build the base Ubuntu root filesystem archive'
	@echo ' - uboot        : Build the board bootloader independently of FPGA and Linux'
	@echo ' - image        : Build the full image'
	@echo '                  Set PASSWORD in the environment to customize the image root password'
	@echo ' - flash        : Flash the existing release ZIP (run image first)'
	@echo ' - block_design : Build the Vivado block design interactively'
	@echo ' - open_project : Open the Vivado .xpr project'
	@echo ' - doctor       : Check requirements for TARGET=all|web|server|fpga|image|flash|os|uboot|api'
	@echo '                  Or TARGET=check; FORMAT=json supported'
	@echo ' - validate     : Validate selected CFG and memory.yml'
	@echo ' - copy         : Copy selected CFG instrument to DEST and set its NAME'
	@echo ' - list         : List available example instruments'
	@echo ' - examples     : Alias for list'

ifneq ($(filter validate,$(MAKECMDGOALS)),)
ifndef CFG
$(call fail,CFG is not defined. Please set CFG to the path of a config.mk file, e.g. `make validate CFG=examples/<board>/<instrument>/config.mk`.)
endif
endif

ifneq ($(filter copy,$(MAKECMDGOALS)),)
ifndef CFG
$(call fail,Use `make copy CFG=examples/<board>/<instrument>/config.mk DEST=examples/<board>/<new-name>`.)
endif
ifndef DEST
$(call fail,DEST is not defined. Set DEST to the new instrument directory.)
endif
endif

ifneq ($(strip $(CFG_REQUIRED_GOALS)),)

ifndef CFG
$(call fail,CFG is not defined. Please set CFG to the path of a config.mk file, e.g. `make CFG=examples/<board>/<instrument>/config.mk`.)
endif

CONFIG_MK := $(CFG)

ifeq ("$(wildcard $(CONFIG_MK))","")
$(call fail,CFG '$(CFG)' does not reference an existing config.mk file.)
endif

BOARD_MK ?= $(BOARD_PATH)/board.mk
DOCKER_MK ?= $(DOCKER_PATH)/docker.mk
FPGA_MK ?= $(FPGA_PATH)/fpga.mk
OS_MK ?= $(OS_PATH)/os.mk
SERVER_MK ?= $(SERVER_PATH)/server.mk
WEB_MK ?= $(WEB_PATH)/web.mk

PROJECT_PATH := $(patsubst %/,%,$(dir $(CONFIG_MK)))
# Resolve CFG before placing artifacts: relative paths containing '..' must not
# escape TMP, and external instruments need a stable cache location.
PROJECT_CANONICAL_PATH := $(realpath $(PROJECT_PATH))
ifeq ($(PROJECT_CANONICAL_PATH),$(SDK_FULL_PATH))
PROJECT_CACHE_PATH := .external/$(shell printf '%s' $(call build_shell_quote,$(PROJECT_CANONICAL_PATH)) | sha256sum | cut -d' ' -f1)
else ifneq ($(filter $(SDK_FULL_PATH)/%,$(PROJECT_CANONICAL_PATH)),)
PROJECT_CACHE_PATH := $(patsubst $(SDK_FULL_PATH)/%,%,$(PROJECT_CANONICAL_PATH))
else
PROJECT_CACHE_PATH := .external/$(shell printf '%s' $(call build_shell_quote,$(PROJECT_CANONICAL_PATH)) | sha256sum | cut -d' ' -f1)
endif
ifneq ($(notdir $(CONFIG_MK)),config.mk)
# Board selectors share sources but must keep generated hardware/software apart.
PROJECT_CACHE_PATH := $(PROJECT_CACHE_PATH)/$(basename $(notdir $(CONFIG_MK)))
endif
TMP_PROJECT_PATH := $(TMP)/$(PROJECT_CACHE_PATH)
TMP_OS_PATH := $(TMP_PROJECT_PATH)/os

XDC :=
CORES :=
DRIVERS :=
WEB_FILES := $(SDK_PATH)/web/main.css $(SDK_PATH)/web/koheron.ts

# Python script that manages the instrument configuration
MAKE_PY = SDK_PATH=$(SDK_PATH) ARCH=$(ARCH) $(VENV)/bin/python3 $(SDK_PATH)/make.py

# Number of CPU cores available for parallel execution
N_CPUS ?= $(shell nproc 2> /dev/null || echo 1)

# TCP / Websocket server executable that communicates with the FPGA
SERVER := $(TMP_PROJECT_PATH)/serverd

VERSION_FILE := $(TMP_PROJECT_PATH)/version

include $(CONFIG_MK)
# Shared instrument fragments participate in FPGA project rebuilds.
CONFIG_MK_DEPS := $(MAKEFILE_LIST)

MEMORY_YML ?= $(PROJECT_PATH)/memory.yml
BD_TCL ?= $(PROJECT_PATH)/block_design.tcl
include $(FPGA_PATH)/lib/dependencies.mk
# Custom instruments retain the conservative shared-library dependency set.
FPGA_LIB_TCL ?= $(wildcard $(FPGA_PATH)/lib/*.tcl)
TCL_FILES ?= $(BD_TCL) $(wildcard $(PROJECT_PATH)/*.tcl $(PROJECT_PATH)/tcl/*.tcl) $(wildcard $(BOARD_PATH)/*.tcl $(BOARD_PATH)/config/*.tcl) $(FPGA_LIB_TCL) $(TCL_EXTRA_FILES)

INSTRUMENT_ZIP := $(TMP_PROJECT_PATH)/$(NAME).zip

ifneq ($(if $(filter-out json,$(FORMAT)),$(VERBOSE)),)
$(info ------------------------)
$(info CONFIG_MK = $(CONFIG_MK))
$(info ------------------------)
$(info VERSION   = $(VERSION))
$(info NAME      = $(NAME))
$(info BD_TCL    = $(BD_TCL))
$(info TCL_FILES = $(TCL_FILES))
$(info XDC       = $(XDC))
$(info CORES     = $(CORES))
$(info DRIVERS   = $(DRIVERS))
$(info WEB_FILES = $(WEB_FILES))
$(info )
endif

include $(BOARD_MK)
ifneq ($(if $(filter-out json,$(FORMAT)),$(VERBOSE)),)
$(info ------------------------)
$(info BOARD_MK = $(BOARD_MK))
$(info ------------------------)
$(info BOARD             = $(BOARD))
$(info PART              = $(PART))
$(info ZYNQ_TYPE         = $(ZYNQ_TYPE))
$(info TMP_OS_BOARD_PATH = $(TMP_OS_BOARD_PATH))
$(info FSBL_PATH         = $(FSBL_PATH))
$(info PATCHES           = $(PATCHES))
$(info )
endif

BITSTREAM := $(TMP_PROJECT_PATH)/$(NAME).bit

include $(OS_PATH)/$(ZYNQ_TYPE).mk
include $(OS_PATH)/linux.mk
include $(DOCKER_MK)
include $(FPGA_MK)
include $(OS_MK)
include $(OS_PATH)/rootfs.mk
include $(SERVER_MK)
include $(WEB_MK)

###############################################################################
# INSTRUMENT
###############################################################################

# The instrument is packaged in a zip file that contains:
# - FPGA bitstream
# - Device tree overlay
# - TCP / Websocket server
# - Web files (HTML, CSS, Javascript)

include $(SDK_PATH)/make/instrument.mk

# Make builds the instrument zip file by default
.PHONY: all
all: $(INSTRUMENT_ZIP) $(BOARD_INSTRUMENT_ZIP)

# The "run" target launches the instrument on the Zynq board
# this is done via the HTTP API (see os/api)
.PHONY: run
run: $(INSTRUMENT_ZIP) $(KOHERON_PYTHON_STAMP)
	$(VENV)/bin/python3 -m koheron.instrument_runner --host $(HOST) --name $(NAME) $(INSTRUMENT_ZIP)
	@echo

.PHONY: test
test: $(KOHERON_PYTHON_STAMP)
	@test -n "$(INSTRUMENT_TEST)" || { echo 'No hardware test script found; use make check for local checks.' >&2; exit 1; }
	HOST=$(call build_shell_quote,$(HOST)) $(VENV)/bin/python3 $(call build_shell_quote,$(INSTRUMENT_TEST))

INSTRUMENT_TEST ?= $(firstword $(wildcard $(PROJECT_PATH)/test.py $(PROJECT_PATH)/python/test.py))

.PHONY: deploy
deploy:
	+@$(MAKE) --no-print-directory $(call build_shell_quote,$(INSTRUMENT_ZIP)) >&2
	@$(SDK_MANAGEMENT_COMMAND) deploy $(call build_shell_quote,$(INSTRUMENT_ZIP)) --name $(call build_shell_quote,$(NAME))

###############################################################################
# C++ CLIENT
###############################################################################
CLIENT_PATH := $(PROJECT_PATH)/client
ifneq ("$(wildcard $(CLIENT_PATH)/client.mk)","")
-include $(CLIENT_PATH)/client.mk
else
.PHONY: client
client:
	@echo 'No client available for this instrument'
endif

###############################################################################
# PYTHON
###############################################################################
PYTHON_PATH := $(SDK_PATH)/python
PYTHON_MK ?= $(PYTHON_PATH)/python.mk
include $(PYTHON_MK)

###############################################################################
# CLEAN TARGETS
###############################################################################

# The "clean" target only removes the files related to the instrument specified by $(NAME)
# Use "clean_all" to remove everything
.PHONY: clean
clean:
	$(HOST_PYTHON) $(SDK_PATH)/python/koheron/safe_clean.py --sdk-path $(call build_shell_quote,$(SDK_FULL_PATH)) --root $(call build_shell_quote,$(TMP)) --target $(call build_shell_quote,$(TMP_PROJECT_PATH))

else

DOCKER_IMAGE ?= cross-armhf:$(DOCKER_UBUNTU_VERSION)
WEB_DOCKER_IMAGE ?= koheron-web:node24

endif

.PHONY: clean_all
clean_all:
	$(HOST_PYTHON) $(SDK_PATH)/python/koheron/safe_clean.py --sdk-path $(call build_shell_quote,$(SDK_FULL_PATH)) --root $(call build_shell_quote,$(TMP)) --all

SDK_INFO_VARS := SDK_PATH CONFIG_MK NAME VERSION BOARD BOARD_MK PART ZYNQ_TYPE UBUNTU_ARCH \
  MEMORY_YML BD_TCL DRIVERS WEB_FILES VIVADO_VERSION VIVADO_PATH VITIS_PATH \
  KOHERON_VERSION GCC_ARCH GCC_VERSION KERNEL_CC UBOOT_CC OS_HOSTCC \
  LINUX_VERSION UBOOT_VERSION UBUNTU_VERSION DOCKER_IMAGE WEB_DOCKER_IMAGE \
  MODE FPGA_SYNTH_MODE ENFORCE_TIMING N_CPUS INSTRUMENT_ZIP BOARD_INSTRUMENT_ZIP \
  BITSTREAM SERVER DRIVERS_JSON_OUT RELEASE_ZIP MANIFEST_TXT INSTRUMENT_TEST FSBL_STDIO
SDK_INFO_ARGS = $(foreach K,$(SDK_INFO_VARS),$(call build_shell_quote,$(K)=$($(K))))
SDK_INFO_COMMAND = $(HOST_PYTHON) $(call build_shell_quote,$(SDK_PATH)/python/koheron/sdk_info.py)
SDK_MANAGEMENT_COMMAND = $(HOST_PYTHON) $(call build_shell_quote,$(SDK_PATH)/python/koheron/management.py) \
  --host $(call build_shell_quote,$(HOST)) --timeout $(call build_shell_quote,$(TIMEOUT)) \
  --format $(call build_shell_quote,$(FORMAT))

.PHONY: info
info:
	@$(SDK_INFO_COMMAND) --format $(call build_shell_quote,$(FORMAT)) $(SDK_INFO_ARGS)

.PHONY: check
check:
	@$(if $(CFG),$(SDK_INFO_COMMAND) --format json $(SDK_INFO_ARGS) |,) $(HOST_PYTHON) $(call build_shell_quote,$(SDK_PATH)/python/koheron/check.py) \
		--sdk-path $(call build_shell_quote,$(SDK_PATH)) --format $(call build_shell_quote,$(FORMAT)) $(if $(CFG),--settings-stdin,)

.PHONY: status logs
status:
	@$(SDK_MANAGEMENT_COMMAND) status

logs:
	@$(SDK_MANAGEMENT_COMMAND) logs --limit $(call build_shell_quote,$(LOG_LIMIT))

.PHONY: list examples
list:
	@python3 "$(SDK_PATH)/python/koheron/list_examples.py" --sdk-path "$(SDK_PATH)"

examples: list

.PHONY: copy
copy:
	@python3 "$(SDK_PATH)/python/koheron/copy_instrument.py" \
		--sdk-path "$(SDK_PATH)" --cfg "$(CFG)" --destination "$(DEST)"

.PHONY: doctor
doctor:
	@$(if $(CFG),$(SDK_INFO_COMMAND) --format json $(SDK_INFO_ARGS) |,) $(HOST_PYTHON) "$(SDK_PATH)/python/koheron/doctor.py" \
		--sdk-path "$(SDK_PATH)" \
		--target $(call build_shell_quote,$(TARGET)) --format $(call build_shell_quote,$(FORMAT)) \
		--python $(call build_shell_quote,$(HOST_PYTHON)) \
		--docker-image $(call build_shell_quote,$(DOCKER_IMAGE)) --web-image $(call build_shell_quote,$(WEB_DOCKER_IMAGE)) \
		--xilinx-version "$(VIVADO_VERSION)" \
		--vivado-path "$(VIVADO_PATH)" \
		--vitis-path "$(VITIS_PATH)" $(if $(CFG),--settings-stdin,)

.PHONY: validate
validate: $(PYTHON_REQUIREMENTS_STAMP)
	"$(VENV)/bin/python$(PYTHON_VERSION)" "$(SDK_PATH)/python/koheron/validate_config.py" \
		--sdk-path "$(SDK_PATH)" \
		--cfg "$(CFG)"

###############################################################################
# PYTHON SETUP
###############################################################################

PYTHON_PACKAGE_FILES := $(shell find $(SDK_PATH)/python -type f \
	\( -name '*.py' -o -name 'setup.py' -o -name 'pyproject.toml' -o -name 'setup.cfg' \) 2>/dev/null)

# Explicit install goals repair environments whose stamps survived a Python upgrade.
ifneq ($(filter python_requirements,$(MAKECMDGOALS)),)
.PHONY: $(PYTHON_REQUIREMENTS_STAMP)
endif
ifneq ($(filter koheron_python,$(MAKECMDGOALS)),)
.PHONY: $(KOHERON_PYTHON_STAMP)
ifeq ($(realpath $(VENV)/bin/python$(PYTHON_VERSION)),)
.PHONY: $(PYTHON_REQUIREMENTS_STAMP)
endif
endif

$(PYTHON_REQUIREMENTS_STAMP): $(SDK_PATH)/requirements.txt
	@mkdir -p $(@D)
	@interpreter="$(VENV)/bin/python$(PYTHON_VERSION)"; \
	if [ -L "$$interpreter" ] && [ ! -e "$$interpreter" ]; then \
		unlink "$$interpreter"; \
	fi; \
	[ -x "$$interpreter" ] || python$(PYTHON_VERSION) -m venv "$(VENV)"
	@$(VENV)/bin/python$(PYTHON_VERSION) -m ensurepip --upgrade >/dev/null
	@$(VENV)/bin/python$(PYTHON_VERSION) -m pip install --upgrade pip
	@$(VENV)/bin/python$(PYTHON_VERSION) -m pip install -r $(SDK_PATH)/requirements.txt
	@touch $@
	$(call ok,python requirements)

$(KOHERON_PYTHON_STAMP): $(PYTHON_REQUIREMENTS_STAMP) $(PYTHON_PACKAGE_FILES)
	@$(VENV)/bin/python$(PYTHON_VERSION) -m pip install $(SDK_PATH)/python
	@touch $@
	$(call ok,koheron python package)

.PHONY: python_requirements koheron_python
python_requirements: $(PYTHON_REQUIREMENTS_STAMP)
koheron_python: $(KOHERON_PYTHON_STAMP)

DISTRO := $(shell bash ./.setup/get_distro.sh)
.PHONY: setup
setup:
	sudo bash .setup/install_dependencies_$(DISTRO).sh
	$(MAKE) --no-print-directory python_requirements koheron_python
	bash docker/install_docker_$(DISTRO).sh
	sudo usermod -aG docker $(shell whoami)
	@if ! docker info >/dev/null 2>&1; then \
		sudo setfacl -m u:$(shell id -u):rw /var/run/docker.sock; \
	fi
	docker build -f $(DOCKER_PATH)/Dockerfile --build-arg UBUNTU_VERSION=$(DOCKER_UBUNTU_VERSION) --build-arg GCC_VERSION=$(GCC_VERSION) -t $(DOCKER_IMAGE) $(DOCKER_PATH)
	docker build -f $(WEB_PATH)/Dockerfile.web -t $(WEB_DOCKER_IMAGE) $(WEB_PATH)
	@echo 'Setup complete.'
