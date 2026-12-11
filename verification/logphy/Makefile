VERIFY_DIR := $(abspath $(dir $(lastword $(MAKEFILE_LIST))))
REPO_DIR := $(abspath $(VERIFY_DIR)/../..)
RTL_DIR := $(REPO_DIR)/scala/generatedVerilog/logphy
VERIFY_FILELIST := $(VERIFY_DIR)/verible.filelist
BUILD_DIR := $(VERIFY_DIR)/build

.DEFAULT_GOAL := sim

.PHONY: rtl sim clean clean-rtl

# Generate LogPHY RTL.
rtl:
	@if [ ! -d "$(RTL_DIR)" ]; then \
		cd "$(REPO_DIR)/scala" && \
			./mill runMain edu.berkeley.cs.uciedigital.logphy.MainLogicalPhy; \
	fi

# Run Xcelium from the build directory.
sim: rtl
	mkdir -p "$(BUILD_DIR)"
	export PATH="/share/instsww/cadence/XCELIUM2509/bin:$$PATH"; \
	export PATH="/share/instsww/cadence/XCELIUM2509/tools/bin:$$PATH"; \
	cd "$(BUILD_DIR)" && \
		xrun -64bit -sv -uvm \
			-coverage u \
			-covoverwrite \
			-timescale 1ns/1ps \
			-F "$(RTL_DIR)/filelist.f" \
			-F "$(VERIFY_FILELIST)" \
			-incdir "$(RTL_DIR)" \
			-top tb_top \
			+dump_waves \
			+UVM_TIMEOUT=100000,NO \
			-l logphy.log \
			-history_file logphy.history \
			-access +rwc

clean:
	rm -rf "$(BUILD_DIR)"

clean-rtl:
	rm -rf "$(RTL_DIR)"

# The relocated UVM reset bench owns its build, run, and coverage rules.
RESET_DIR := $(VERIFY_DIR)/reset
RESET_MAKE_ARGS = $(if $(OUT),OUT="$(abspath $(OUT))") \
                  $(if $(UVM_BUILD),BUILD="$(abspath $(UVM_BUILD))") \
                  $(if $(UVM_SRC),UVM_SRC="$(abspath $(UVM_SRC))") \
                  $(if $(and $(UVM_JOBS),$(filter undefined,$(origin JOBS))),JOBS="$(UVM_JOBS)") \
                  $(if $(and $(SCENARIO),$(filter undefined,$(origin MODE))),MODE="$(SCENARIO)")

.PHONY: uvm-build uvm-run

uvm-build:
	$(MAKE) -C "$(RESET_DIR)" build $(RESET_MAKE_ARGS)

uvm-run:
	$(MAKE) -C "$(RESET_DIR)" run $(RESET_MAKE_ARGS)
