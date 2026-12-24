SOURCES=-I./rtl/cpu \

TOP = tb
INCL = -y rtl/cpu -y rtl/uncore -y rtl/ram

OPTS = -Wno-fatal -Wno-TIMESCALEMOD -DSIMULATION --no-timing
OPTS += --cc --exe --build --trace
OPTS += -DSPI
# OPTS += -DVENDOR_RAM

# simulation
APP ?= hello # runtime app. Specify from cli

# 40k is Enough for the boot banner + "hello world" (the banner alone needs ~30k).
CYCLES=14000
SIMOPTS=+verbose
SIMOPTS+=+trace

SIM_UNITS := cpu io

lint-cpu:
	@verilator --lint-only -Wno-TIMESCALEMOD $(SOURCES) $(INCL) --top-module $(TOP) sim/unit/io/tb.sv

$(addprefix sim-,$(SIM_UNITS)): sim-%:firmware
	@mkdir -p obj_dir/$*
	verilator ${OPTS} ${SOURCES} $(INCL) \
		--top-module $(TOP) -Mdir obj_dir/$* \
		sim/unit/$*/tb.sv sim/unit/$*/sim.cpp

	@./obj_dir/$*/V$(TOP) +firmware=firmware/hex/$(APP).hex \
		+cycles=$(CYCLES) $(SIMOPTS)

firmware: simclean
	@make -C firmware APPLICATION=$(APP) NO_UART_BOOT=1 NOBANNER=1

softclean:
	@cd firmware && make clean

simclean: softclean
	@rm -f *.vcd
	@echo "Simplean done!"

.PHONY: $(addprefix sim-,$(SIM_UNITS)) firmware softclean simclean lint-cpu