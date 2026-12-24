include sim.mk
include syn.mk

clean: simclean
	@rm -rf $(BUILDDIR)
	@rm -rf obj_dir
	@echo "Done !"