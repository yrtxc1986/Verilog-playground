# 8-bit CPU (MOS 6502) + NES PPU + VGA (Verilator + SDL2)
#
# Examples:
#   make sim                          # Run default smoke test (TOP=counter)
#   make sim TOP=alu                  # Build & simulate rtl/**/alu.sv + tb/tb_alu.cpp
#   make sim TOP=top SDL=1 TRACE=0    # Interactive SDL2 VGA/keyboard simulation
#   make lint TOP=alu                 # Lint single module and its submodules
#   make lint-all                     # Lint all SystemVerilog files under rtl/
#   make wave TOP=alu                 # Open sim/alu.vcd in GTKWave

TOP      ?= counter
TRACE    ?= 1
SDL      ?= 0
SIM_ARGS ?=
TB_EXTRA ?=

RTL_DIRS       := rtl rtl/cpu rtl/ppu rtl/vga rtl/io rtl/mem
RTL_CANDIDATES := $(wildcard $(addsuffix /$(TOP).sv,$(RTL_DIRS)))
RTL            ?= $(firstword $(RTL_CANDIDATES))
RTL_PKGS       := $(sort $(wildcard $(addsuffix /*_pkg.sv,$(RTL_DIRS))))
RTL_INPUTS     := $(filter-out $(RTL),$(RTL_PKGS)) $(RTL)
ALL_RTL        := $(shell find rtl -type f \( -name '*.sv' -o -name '*.svh' \) 2>/dev/null)

TB      ?= tb/tb_$(TOP).cpp
TB_SRCS := $(TB) $(TB_EXTRA)

OBJ_DIR := sim/obj_dir_$(TOP)
BIN     := $(OBJ_DIR)/V$(TOP)
VCD     := sim/$(TOP).vcd

VERILATOR_INC   := $(addprefix -I,$(RTL_DIRS))
VERILATOR_FLAGS := -Wall --cc --exe --build -j 0 --top-module $(TOP) -Mdir $(OBJ_DIR) $(VERILATOR_INC)
CXXFLAGS        := -I$(CURDIR)/tb

ifeq ($(TRACE),1)
VERILATOR_FLAGS += --trace
CXXFLAGS        += -DVM_TRACE_ENABLED
endif

ifeq ($(SDL),1)
SDL_CFLAGS      := $(shell pkg-config --cflags sdl2)
SDL_LIBS        := $(shell pkg-config --libs sdl2)
CXXFLAGS        += $(SDL_CFLAGS) -DUSE_SDL2
VERILATOR_FLAGS += -LDFLAGS "$(SDL_LIBS)"
endif

VERILATOR_FLAGS += -CFLAGS "$(CXXFLAGS)"

.PHONY: all build sim lint lint-all wave clean clean-all help

all: sim

build: $(BIN)

$(BIN): $(ALL_RTL) $(TB_SRCS)
	@if [ -z "$(RTL)" ] || [ ! -f "$(RTL)" ]; then \
		echo "Error: cannot find $(TOP).sv in: $(RTL_DIRS)"; \
		exit 1; \
	fi
	@if [ ! -f "$(TB)" ]; then \
		echo "Error: cannot find testbench $(TB)"; \
		exit 1; \
	fi
	mkdir -p sim
	verilator $(VERILATOR_FLAGS) $(RTL_INPUTS) $(TB_SRCS)

sim: $(BIN)
	./$(BIN) $(SIM_ARGS)
	@if [ "$(TRACE)" = "1" ] && [ -f "$(VCD)" ]; then \
		echo "Waveform generated at $(VCD)"; \
	fi

lint:
	@if [ -z "$(RTL)" ] || [ ! -f "$(RTL)" ]; then \
		echo "Error: cannot find $(TOP).sv in: $(RTL_DIRS)"; \
		exit 1; \
	fi
	verilator --lint-only -Wall $(VERILATOR_INC) --top-module $(TOP) $(RTL_INPUTS)

lint-all:
	@sv_files=$$(find rtl -type f -name '*.sv' ! -name '*_pkg.sv' | sort); \
	if [ -z "$$sv_files" ]; then \
		echo "No .sv modules found under rtl/"; \
		exit 0; \
	fi; \
	for f in $$sv_files; do \
		mod=$$(basename "$$f" .sv); \
		echo "[LINT] $$f (top=$$mod)"; \
		verilator --lint-only -Wall $(VERILATOR_INC) --top-module "$$mod" $(RTL_PKGS) "$$f" || exit 1; \
	done

wave:
	@if [ ! -f "$(VCD)" ]; then \
		echo "Error: waveform $(VCD) not found. Run 'make sim TOP=$(TOP) TRACE=1' first."; \
		exit 1; \
	fi
	gtkwave "$(VCD)" &

clean:
	rm -rf $(OBJ_DIR) $(VCD)

clean-all:
	rm -rf sim/obj_dir sim/obj_dir_* sim/*.vcd sim/*.fst

help:
	@echo "8-bit CPU + VGA Verilator Build System"
	@echo "  make sim [TOP=<mod>] [TRACE=1|0] [SDL=0|1] [TB_EXTRA=...] [SIM_ARGS=...]"
	@echo "  make build [TOP=<mod>] [TRACE=1|0] [SDL=0|1]"
	@echo "  make lint [TOP=<mod>]"
	@echo "  make lint-all"
	@echo "  make wave [TOP=<mod>]"
	@echo "  make clean [TOP=<mod>]"
	@echo "  make clean-all"
