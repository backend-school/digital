TOP = tb
SOURCES=-I./rtl/block0
INCL = -y rtl/cpu/block0

OPTS=-Wno-fatal -Wno-TIMESCALEMOD --binary --timing -Wall
OPTS += --trace

lint:
	@verilator --lint-only -Wno-TIMESCALEMOD $(SOURCES) $(INCL) --top-module $(TOP) sim/unit/block0/tb.sv

sim:
	@verilator $(OPTS) $(SOURCES) $(INCL) --top-module $(TOP) sim/unit/block0/tb.sv -o tb
	@./obj_dir/tb

view:
	@surfer -s waveforms/sim.surf.ron sim.vcd &

simclean:
	@rm -f *.vcd

.PHONY: simclean lint clean sim