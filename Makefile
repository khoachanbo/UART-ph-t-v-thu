.PHONY: wave sim synth demo mismatch power twoclock lint clean
RTL = rtl/baud_gen.sv rtl/uart_tx.sv rtl/uart_rx.sv rtl/top.sv
OVS ?= 16
LIB ?= sky130.lib
LIB_URL = https://raw.githubusercontent.com/The-OpenROAD-Project/OpenROAD-flow-scripts/master/flow/platforms/sky130hd/lib/sky130_fd_sc_hd__tt_025C_1v80.lib
VFLAGS = -Wno-fatal

sim:
	@mkdir -p build
	@for tb in tb_uart_rx tb_loopback tb_corner tb_rx_break tb_rx_random; do for b in 9600 115200; do for o in 16 8; do \
	  d=build/$${tb}_$${b}_$$o; \
	  verilator --binary --timing --assert $(VFLAGS) --top-module $$tb -GBAUD=$$b -GOVS=$$o \
	    --Mdir $$d $(RTL) tb/$$tb.sv > $$d.log 2>&1 || { cat $$d.log; exit 1; }; \
	  $$d/V$$tb || exit 1; \
	done; done; done

mismatch:
	@mkdir -p build
	@for o in 16 8; do \
	  verilator --cc --exe --build -O3 $(VFLAGS) --top-module uart_rx -GOVS=$$o -CFLAGS "-DOVS=$$o -O3" \
	    --Mdir build/mm_$$o $(RTL) $(CURDIR)/sim/mismatch.cpp > build/mm_$$o.log 2>&1 || { cat build/mm_$$o.log; exit 1; }; \
	  build/mm_$$o/Vuart_rx > build/mismatch_$$o.csv || exit 1; \
	done
	python3 sim/plot.py

demo:
	@mkdir -p build
	@verilator --cc --exe --build $(VFLAGS) --top-module top -GOVS=$(OVS) --Mdir build/demo $(RTL) $(CURDIR)/sw/demo.cpp > build/demo.log 2>&1 || { cat build/demo.log; exit 1; }
	@build/demo/Vtop

power:
	@mkdir -p build
	@for o in 16 8; do \
	  verilator --cc --exe --build --trace $(VFLAGS) --top-module top -GOVS=$$o \
	    --Mdir build/pw_$$o $(RTL) $(CURDIR)/sw/power.cpp > build/pw_$$o.log 2>&1 || { cat build/pw_$$o.log; exit 1; }; \
	  build/pw_$$o/Vtop && printf 'x%s bit dao/chu ky: ' $$o && python3 sw/toggles.py build/power.vcd; \
	done

$(LIB):
	curl -fL -o $@ $(LIB_URL)

synth: $(LIB)
	@mkdir -p build
	@for o in 16 8; do \
	  yosys -q -l build/synth_$$o.log -p "read_verilog -sv $(RTL); chparam -set OVS $$o top; synth -flatten -top top; ltp -noff; dfflibmap -liberty $(LIB); abc -liberty $(LIB); tee -o build/stat_$$o.txt stat -liberty $(LIB)" 2>build/synth_$$o.err || { cat build/synth_$$o.err; exit 1; }; \
	  echo "== x$$o"; grep "Longest topological" build/synth_$$o.log; grep -E "Number of cells|Chip area|__df" build/stat_$$o.txt; \
	done

lint:
	verilator --lint-only -Wall -Wno-WIDTHTRUNC --top-module top $(RTL)

clean:
	rm -rf build

TC_OVS ?= 16 8
twoclock:
	@mkdir -p build
	@for o in $(TC_OVS); do \
	  verilator --cc --exe --build -O3 $(VFLAGS) --top-module top -GOVS=$$o -CFLAGS "-DOVS=$$o -O3" \
	    --Mdir build/tc_$$o $(RTL) $(CURDIR)/sim/two_clock.cpp > build/tc_$$o.log 2>&1 || { cat build/tc_$$o.log; exit 1; }; \
	  build/tc_$$o/Vtop > build/twoclock_$$o.csv || exit 1; \
	done

wave:
	@mkdir -p build
	@verilator --cc --exe --build $(VFLAGS) --top-module top --Mdir build/wave $(RTL) $(CURDIR)/sim/wave.cpp > build/wave.log 2>&1 || { cat build/wave.log; exit 1; }
	@build/wave/Vtop > build/wave.csv
	python3 sim/wave.py
