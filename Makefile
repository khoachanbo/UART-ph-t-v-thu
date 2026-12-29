.PHONY: sim clean
SRC = rtl/baud_gen.sv rtl/uart_rx.sv tb/tb_uart_rx.sv

sim:
	@mkdir -p build
	@for b in 9600 115200; do for o in 16 8; do \
	  verilator --binary --timing -Wno-fatal --top-module tb_uart_rx -GBAUD=$$b -GOVS=$$o \
	    --Mdir build/b$${b}_o$$o $(SRC) > build/b$${b}_o$$o.log 2>&1 || { cat build/b$${b}_o$$o.log; exit 1; }; \
	  build/b$${b}_o$$o/Vtb_uart_rx || exit 1; \
	done; done

clean:
	rm -rf build
