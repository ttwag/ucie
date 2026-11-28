VERIFY_DIR := $(abspath $(dir $(lastword $(MAKEFILE_LIST))))
REPO_DIR := $(abspath $(VERIFY_DIR)/../..)
RTL_DIR := $(REPO_DIR)/scala/generatedVerilog/logphy
VERIFY_FILELIST := $(VERIFY_DIR)/verible.filelist

.DEFAULT_GOAL := sim

.PHONY: rtl sim clean clean-rtl

# Generate LogPHY RTL.
rtl:
	cd "$(REPO_DIR)/scala" && \
		./mill runMain edu.berkeley.cs.uciedigital.logphy.MainLogicalPhy

# Run Xcelium from the verification directory.
sim: rtl
	export PATH="/share/instsww/cadence/XCELIUM2509/bin:$$PATH"; \
	export PATH="/share/instsww/cadence/XCELIUM2509/tools/bin:$$PATH"; \
	cd "$(VERIFY_DIR)" && \
		xrun -64bit -sv \
			-timescale 1ns/1ps \
			-F "$(RTL_DIR)/filelist.f" \
			-F "$(VERIFY_FILELIST)" \
			-incdir "$(RTL_DIR)" \
			-top tb_top \
			-access +rwc

clean:
	rm -rf "$(VERIFY_DIR)/xcelium.d"
	rm -f "$(VERIFY_DIR)/xrun.log" \
		"$(VERIFY_DIR)/xrun.history"

clean-rtl:
	rm -rf "$(RTL_DIR)"

# Reusable UVM bench for the checked-in generated RTL.
VERILATOR ?= verilator
UVM_SRC ?= $(HOME)/tools/uvm-core/src
UVM_BUILD ?= $(VERIFY_DIR)/out/logphy_uvm
UVM_JOBS ?= 8
SEED ?= 1
SCENARIO ?= random
CASES ?=
MIN_CASES ?= 4
MAX_CASES ?= 8
UVM_ARGS ?=
UVM_BUILD_DIR := $(abspath $(UVM_BUILD))
UVM_SOURCE_DIR := $(abspath $(UVM_SRC))
UVM_SIM := $(UVM_BUILD_DIR)/Vlogphy_uvm_top

.PHONY: uvm-build uvm-reset uvm-reset-sweep uvm-run
uvm-build:
	@test -f "$(UVM_SOURCE_DIR)/uvm_pkg.sv" || (echo 'Set UVM_SRC to the UVM source directory'; exit 1)
	@mkdir -p "$(UVM_BUILD_DIR)"
	cd "$(RTL_DIR)" && $(VERILATOR) --binary --timing --assert --coverage-user -Wno-fatal -j $(UVM_JOBS) \
	  --top-module logphy_uvm_top --Mdir "$(UVM_BUILD_DIR)" \
	  +define+UVM_NO_DPI +define+LOGPHY_FORMAL \
	  "+incdir+$(UVM_SOURCE_DIR)" "+incdir+$(VERIFY_DIR)" "$(UVM_SOURCE_DIR)/uvm_pkg.sv" \
	  -f filelist.f "$(VERIFY_DIR)/logphy_interface.sv" \
	  "$(VERIFY_DIR)/logphy_wrapper.sv" "$(VERIFY_DIR)/logphy_uvm_pkg.sv" \
	  "$(VERIFY_DIR)/logphy_uvm_top.sv"

uvm-reset: uvm-build
	@$(MAKE) --no-print-directory -C "$(VERIFY_DIR)" uvm-run

uvm-reset-sweep: uvm-build
	@$(MAKE) --no-print-directory -C "$(VERIFY_DIR)" uvm-run SCENARIO=sweep

uvm-run:
	@result="$(UVM_BUILD_DIR)/reset-$(SCENARIO)-$(SEED)"; status=0; \
	  "$(UVM_SIM)" "+verilator+seed+$(SEED)" "+LOGPHY_SEED=$(SEED)" \
	  "+LOGPHY_SCENARIO=$(SCENARIO)" "+LOGPHY_MIN_CASES=$(MIN_CASES)" \
	  "+LOGPHY_MAX_CASES=$(MAX_CASES)" $(if $(CASES),"+LOGPHY_CASES=$(CASES)") \
	  "+verilator+coverage+file+$$result.dat" $(UVM_ARGS) > "$$result.log" 2>&1 || status=$$?; \
	  cat "$$result.log"; test "$$status" -eq 0 && \
	  grep -Eq '^UVM_ERROR[[:space:]]*:[[:space:]]*0$$' "$$result.log" && \
	  grep -Eq '^UVM_FATAL[[:space:]]*:[[:space:]]*0$$' "$$result.log"
