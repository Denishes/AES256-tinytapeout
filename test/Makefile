TEST_DIR := $(abspath $(dir $(lastword $(MAKEFILE_LIST))))
SIM ?= icarus
TOPLEVEL_LANG = verilog
PROJECT_SOURCES = tt_um_dinis_aes256.v AES_Encryption.v SubBytes.v Shift_Rows.v MixColumn.v Sbox.v
TOPLEVEL = tb
MODULE = test
COMPILE_ARGS += -g2012
ifeq ($(GATES),yes)
COMPILE_ARGS += -DGL_TEST -DFUNCTIONAL -DUSE_POWER_PINS -DSIM
VERILOG_SOURCES += $(PDK_ROOT)/sky130A/libs.ref/sky130_fd_sc_hd/verilog/primitives.v
VERILOG_SOURCES += $(PDK_ROOT)/sky130A/libs.ref/sky130_fd_sc_hd/verilog/sky130_fd_sc_hd.v
VERILOG_SOURCES += $(TEST_DIR)/gate_level_netlist.v
else
VERILOG_SOURCES += $(addprefix $(TEST_DIR)/../src/,$(PROJECT_SOURCES))
endif
VERILOG_SOURCES += $(TEST_DIR)/tb.v
include $(shell cocotb-config --makefiles)/Makefile.sim
