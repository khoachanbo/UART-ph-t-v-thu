# UART phat va thu 8N1 (SystemVerilog) - De 6

Can Ubuntu 24.04:
    sudo apt install verilator build-essential yosys curl python3-matplotlib

- make sim      : testbench bo thu va loopback (9600, 115200; x16, x8)
- make synth    : tong hop SKY130 (tu tai sky130.lib neu chua co; hay thay bang file .lib cua giang vien)
- make demo     : go chu, nhan lai qua loopback (OVS=8 de chon x8; Ctrl+D de thoat)
- make mismatch : thi nghiem lech baud (khoang 3-5 phut)
- make power    : dem bit dao trung binh moi chu ky

Co dung AI (Claude) de viet RTL, testbench, script va ban nhap bao cao.
