include $(dir $(lastword $(MAKEFILE_LIST)))../make/dependencies.mk
FPGA_PATH := $(FPGA_PATH)
TMP_FPGA_PATH := $(TMP_PROJECT_PATH)/fpga

$(TMP_FPGA_PATH):
	@mkdir -p $@

# Global synthesis is the default; per-IP synthesis trades a slower cold build
# for reusable output products when iterating on a design or another instrument.
FPGA_SYNTH_MODE ?= global
FPGA_VERILOG_DEFINES ?=
export FPGA_VERILOG_DEFINES
ifneq ($(FPGA_SYNTH_MODE),global)
ifneq ($(FPGA_SYNTH_MODE),ip)
$(error FPGA_SYNTH_MODE must be global or ip)
endif
endif
FPGA_IP_CACHE := $(abspath $(TMP)/ip-cache/$(VIVADO_VERSION))
export FPGA_SYNTH_MODE FPGA_IP_CACHE

# One settings snapshot also detects switching back to an earlier selection.
PROJECT_HDL_FILES := $(wildcard $(PROJECT_PATH)/*.v $(PROJECT_PATH)/*.sv $(PROJECT_PATH)/*.vhd)
PROJECT_TCL_FILES := $(filter-out $(FPGA_IMPL_TCL),$(TCL_FILES))
FPGA_PROJECT_STAMP := $(TMP_FPGA_PATH)/.project-settings
$(eval $(call build_settings_stamp,$(FPGA_PROJECT_STAMP),\
    $$(call build_shell_quote,MODE=$$(MODE)) \
    $$(call build_shell_quote,SYNTH=$$(FPGA_SYNTH_MODE)) \
    $$(call build_shell_quote,DEFINES=$$(FPGA_VERILOG_DEFINES)) \
    $$(call build_shell_quote,BOARD=$$(BOARD_PATH)) \
    $$(call build_shell_quote,BD=$$(BD_TCL)) \
    $$(call build_shell_quote,XDC=$$(XDC)) \
    $$(call build_shell_quote,CORES=$$(CORES)) \
    $$(call build_shell_quote,HDL=$$(PROJECT_HDL_FILES)) \
    $$(call build_shell_quote,TCL=$$(PROJECT_TCL_FILES))))

VIVADO_LOG_FILTER := $(FPGA_PATH)/vivado/vivado-log-filter.awk
VIVADO_FILTER := awk -f $(VIVADO_LOG_FILTER)

VIVADO := source $(VIVADO_PATH)/settings64.sh && env -u BASH_ENV vivado -nolog -nojournal -notrace
VIVADO_BATCH := $(VIVADO) -mode batch

# Examples may set ENFORCE_TIMING := 1 in config.mk to fail FPGA builds on
# routed timing violations. By default, builds only report and warn.
ENFORCE_TIMING ?= 0
ifneq ($(ENFORCE_TIMING),0)
ifneq ($(ENFORCE_TIMING),1)
$(error ENFORCE_TIMING must be 0 or 1)
endif
endif
export ENFORCE_TIMING
FPGA_TIMING_STAMP := $(TMP_FPGA_PATH)/.timing-settings
$(eval $(call build_settings_stamp,$(FPGA_TIMING_STAMP),$$(call build_shell_quote,ENFORCE_TIMING=$$(ENFORCE_TIMING))))

# Cores
###############################################################################
TMP_CORES_PATH := $(TMP_PROJECT_PATH)/cores
$(TMP_CORES_PATH)/: ; @mkdir -p $@

FPGA_TOOL_STAMP := $(TMP_CORES_PATH)/.vivado-settings
$(eval $(call build_settings_stamp,$(FPGA_TOOL_STAMP),\
    $$(call build_shell_quote,VERSION=$$(VIVADO_VERSION)) \
    $$(call build_shell_quote,PATH=$$(VIVADO_PATH)) \
    $$(call build_shell_quote,PART=$$(PART))))

# Testbenches are excluded from the packaged synthesis core in core.tcl.
core_package_files = $(filter-out %_tb.v %_tb.sv %_tb.vh %_tb.vhd %_tb.vhdl,$(wildcard $(1)/*.v $(1)/*.sv $(1)/*.vh $(1)/*.vhd $(1)/*.vhdl $(1)/*.xci $(1)/*.xdc $(1)/*.tcl $(1)/*.mem $(1)/*.md))
CORE_SOURCE_STAMPS := $(foreach core,$(CORES),$(TMP_CORES_PATH)/.$(notdir $(core))-sources)
$(foreach core,$(CORES),$(eval $(call build_settings_stamp,$(TMP_CORES_PATH)/.$(notdir $(core))-sources,$(foreach file,$(call core_package_files,$(core)),$(call build_shell_quote,$(file))))))

define make_core_target
$(TMP_CORES_PATH)/$(notdir $1)/component.xml: \
    $(call core_package_files,$1) $1/core_config.tcl $(FPGA_PATH)/vivado/core.tcl $(FPGA_TOOL_STAMP) $(TMP_CORES_PATH)/.$(notdir $1)-sources | $(TMP_CORES_PATH)/
	$(VIVADO_BATCH) -source $(FPGA_PATH)/vivado/core.tcl -tclargs $1 $(PART) $(TMP_CORES_PATH) 1
	$(call ok,$$@)
endef
$(foreach core,$(CORES),$(eval $(call make_core_target,$(core))))

CORES_COMPONENT_XML := $(addsuffix /component.xml,$(addprefix $(TMP_CORES_PATH)/,$(notdir $(CORES))))

.PHONY: cores
cores: $(CORES_COMPONENT_XML)
	$(call ok,$@)

# Vivado project
###############################################################################

MEMORY_TCL := $(TMP_FPGA_PATH)/memory.tcl

$(MEMORY_TCL): $(MEMORY_YML) $(FPGA_PATH)/memory.tcl $(MAKE_PY_SOURCES) | $(PYTHON_REQUIREMENTS_STAMP)
	$(MAKE_PY) --memory_tcl $@ $(MEMORY_YML)
	$(call ok,$@)

.PHONY: xpr
xpr: $(TMP_FPGA_PATH)/$(NAME).xpr.stamp

export SDK_PATH
export NAME
export PROJECT_PATH
export PART
export BOARD_PATH
export MODE
export TMP_FPGA_PATH
export TMP_CORES_PATH
export XDC
export VENV
export BD_TCL

$(TMP_FPGA_PATH)/$(NAME).xpr.stamp: $(FPGA_PROJECT_STAMP) $(FPGA_TOOL_STAMP) $(MEMORY_TCL) $(PROJECT_TCL_FILES) $(PROJECT_HDL_FILES) $(CORES_COMPONENT_XML) $(XDC) $(CONFIG_MK_DEPS) $(BOARD_MK) $(FPGA_PATH)/lib/dependencies.mk $(FPGA_PATH)/vivado/block_design.tcl $(FPGA_PATH)/vivado/project.tcl | $(TMP_FPGA_PATH)/
	$(VIVADO_BATCH) -source $(FPGA_PATH)/vivado/project.tcl 2>&1 | $(VIVADO_FILTER)
	touch $@
	$(call ok,$@)

.PHONY: xsa
xsa: $(TMP_FPGA_PATH)/$(NAME).xsa

$(TMP_FPGA_PATH)/$(NAME).xsa: $(TMP_FPGA_PATH)/$(NAME).xpr.stamp $(FPGA_PATH)/vivado/hwdef.tcl | $(TMP_FPGA_PATH)/
	$(VIVADO_BATCH) -source $(FPGA_PATH)/vivado/hwdef.tcl -tclargs $(TMP_FPGA_PATH)/$(NAME).xpr $@ $(N_CPUS) 2>&1 | $(VIVADO_FILTER)
	$(call ok,$@)

.PHONY: fpga
fpga: $(BITSTREAM)

# An FPGA build reports timing and enforces it when requested by the example.
$(BITSTREAM): $(TMP_FPGA_PATH)/$(NAME).xsa $(FPGA_TIMING_STAMP) $(FPGA_PATH)/vivado/bitstream.tcl $(FPGA_PATH)/vivado/timing_check.tcl $(FPGA_IMPL_TCL) | $(TMP_FPGA_PATH)/
	$(VIVADO_BATCH) -source $(FPGA_PATH)/vivado/bitstream.tcl -tclargs $(TMP_FPGA_PATH)/$(NAME).xpr $@ $(ZYNQ_TYPE) $(N_CPUS) $(if $(filter $(abspath $(FPGA_IMPL_TCL)),$(abspath $?)),1,0) 2>&1 | $(VIVADO_FILTER)
	$(call ok,$@)

.PHONY: timing
timing: $(BITSTREAM)
	$(VIVADO_BATCH) -source $(FPGA_PATH)/vivado/timing.tcl -tclargs $(TMP_FPGA_PATH)/$(NAME).xpr $(BITSTREAM) 2>&1 | $(VIVADO_FILTER)
	$(call ok,$@)

$(BITSTREAM).bin: $(BITSTREAM)
	echo "all:{$(BITSTREAM)}" > $(TMP_FPGA_PATH)/overlay.bif
	$(BOOTGEN) -image $(TMP_FPGA_PATH)/overlay.bif -arch $(ZYNQ_TYPE) -process_bitstream bin -w on -o $(BITSTREAM).bin
	$(call ok,$@)

# Build the block design in Vivado GUI
.PHONY: block_design
block_design: $(MEMORY_TCL) $(TCL_FILES) $(CORES_COMPONENT_XML) $(XDC_FILE)
	$(VIVADO) -source $(FPGA_PATH)/vivado/block_design.tcl \
	  -tclargs block_design_ 2>&1 | $(VIVADO_FILTER)

# Open the Vivado project
.PHONY: open_project
open_project: $(TMP_FPGA_PATH)/$(NAME).xpr
	$(VIVADO) -source $(FPGA_PATH)/vivado/open_project.tcl -tclargs $(TMP_FPGA_PATH)/$(NAME).xpr

# Build and test a module in Vivado GUI
.PHONY: test_module
test_module: $(MEMORY_TCL) $(PROJECT_PATH)/*.tcl $(CORES_COMPONENT_XML)
	$(VIVADO) -source $(FPGA_PATH)/vivado/test_module.tcl 2>&1 | $(VIVADO_FILTER)

# Build and test a core in Vivado GUI
CORE ?= $(FPGA_PATH)/cores/pdm_v1_0
.PHONY: test_core
test_core: $(CORE)/core_config.tcl $(wildcard $(CORE)/*.v $(CORE)/*.sv $(CORE)/*.vh $(CORE)/*.vhd $(CORE)/*.vhdl)
	$(VIVADO) -source $(FPGA_PATH)/vivado/test_core.tcl -tclargs $(CORE) 2>&1 | $(VIVADO_FILTER)

# Clean targets
###############################################################################
.PHONY: clean_fpga
clean_fpga:
	rm -rf $(TMP_FPGA_PATH)

.PHONY: clean_cores
clean_cores:
	rm -rf $(TMP_CORES_PATH)

.PHONY: clean_core
clean_core:
	rm -rf $(TMP_CORES_PATH)/$(notdir $(CORE))*
