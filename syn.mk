TECH=sky130hd
BUILDDIR=./build/syn
UNIT=block0

elab:
	@echo "Elaborating RTL design..."
	@mkdir -p $(BUILDDIR)
	@yosys -Q -T -s ./flow/syn/$(UNIT)/elab.ys
	@echo "Done!"

syn:
	@echo "Running CPU IP synthesis for $(TECH)..."
	@mkdir -p $(BUILDDIR)
	@yosys -Q -T -s ./flow/syn/$(UNIT)/syn.ys
	@echo "Done!"

.PHONY: elab syn
