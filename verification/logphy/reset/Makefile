RESET_DIR := $(abspath $(dir $(lastword $(MAKEFILE_LIST))))
LOGPHY_DIR := $(abspath $(RESET_DIR)/..)
RTL := $(RESET_DIR)/rtl

VERILATOR ?= verilator
VERILATOR_COVERAGE ?= verilator_coverage
UVM_SRC ?= $(HOME)/tools/uvm-core/src
JOBS ?= 8
OUT ?= $(RESET_DIR)/out/standalone
OUT_DIR := $(abspath $(OUT))
BUILD := $(OUT_DIR)/build
SIM := $(BUILD)/Vreset_top
SEED ?= 1
MODE ?= sweep
CASES ?=
WINDOW ?= any
TRIGGER ?= any
UVM_ARGS ?=
COVERAGE_INPUTS ?=
REQUIRE_ALL ?= 0

.DEFAULT_GOAL := run
.PHONY: build run merge

SHARED_SV_INPUTS := $(addprefix $(LOGPHY_DIR)/,logphy_interface.sv logphy_wrapper.sv)
SV_INPUTS := $(wildcard $(RESET_DIR)/*.sv $(RESET_DIR)/*.svh) $(SHARED_SV_INPUTS)
RTL_INPUTS := $(addprefix $(RTL)/,$(shell cat "$(RTL)/filelist.f"))
UVM_INPUTS := $(shell find "$(UVM_SRC)" -type f \( -name '*.sv' -o -name '*.svh' \) 2>/dev/null)

build: $(SIM)

$(SIM): $(RESET_DIR)/Makefile $(SV_INPUTS) $(RTL_INPUTS) $(RTL)/filelist.f $(UVM_INPUTS)
	@test -f "$(UVM_SRC)/uvm_pkg.sv" || (echo "Set UVM_SRC to the UVM source directory"; exit 1)
	@mkdir -p "$(BUILD)"
	cd "$(RTL)" && $(VERILATOR) --binary --timing --assert --coverage-user -Wno-fatal -j $(JOBS) \
	  --top-module reset_top --Mdir "$(BUILD)" \
	  +define+UVM_NO_DPI +define+LOGPHY_FORMAL \
	  "+incdir+$(abspath $(UVM_SRC))" "+incdir+$(RESET_DIR)" "$(abspath $(UVM_SRC))/uvm_pkg.sv" \
	  -f filelist.f "$(LOGPHY_DIR)/logphy_interface.sv" "$(LOGPHY_DIR)/logphy_wrapper.sv" \
	  "$(RESET_DIR)/reset_pkg.sv" "$(RESET_DIR)/reset_assertions.sv" \
	  "$(RESET_DIR)/reset_top.sv"

run: build
	@mkdir -p "$(OUT_DIR)/runs"
	@run_dir=$$(mktemp -d "$(OUT_DIR)/runs/reset-$(SEED).XXXXXX") || exit 1; \
	  echo "RESET run output: $$run_dir"; status=0; \
	  "$(SIM)" "+verilator+seed+$(SEED)" "+RESET_SEED=$(SEED)" "+RESET_MODE=$(MODE)" \
	    "+RESET_WINDOW=$(WINDOW)" "+RESET_TRIGGER=$(TRIGGER)" $(if $(CASES),"+RESET_CASES=$(CASES)") \
	    "+verilator+coverage+file+$$run_dir/pending.dat" $(UVM_ARGS) > "$$run_dir/run.log" 2>&1 || status=$$?; \
	  cat "$$run_dir/run.log"; \
	  test "$$status" -eq 0 && \
	  grep -Eq '^UVM_ERROR[[:space:]]*:[[:space:]]*0$$' "$$run_dir/run.log" && \
	  grep -Eq '^UVM_FATAL[[:space:]]*:[[:space:]]*0$$' "$$run_dir/run.log" && \
	  test -s "$$run_dir/pending.dat" && mv "$$run_dir/pending.dat" "$$run_dir/coverage.dat"

merge:
	python3 "$(RESET_DIR)/merge_coverage.py" --tool "$(VERILATOR_COVERAGE)" \
	  --out "$(OUT_DIR)" $(if $(filter 1,$(REQUIRE_ALL)),--require-all) $(COVERAGE_INPUTS)
