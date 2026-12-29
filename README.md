# UART phát và thu 8N1 (SystemVerilog)

Đồ án Thiết kế RTL, đề 6: bộ phát và bộ thu UART, clock 50 MHz, 9600 và 115200 baud, lấy mẫu ×16 hoặc ×8.

## Cài đặt (Ubuntu 24.04)

```sh
sudo apt install verilator build-essential yosys curl python3-matplotlib
```

## Cách chạy

| Lệnh | Chức năng |
|---|---|
| `make sim` | Chạy testbench bộ thu và loopback |
| `make demo` | Gõ chữ, nhận lại qua loopback (`OVS=8` để chọn ×8, `Ctrl+D` để thoát) |
| `make synth` | Tổng hợp với thư viện SKY130 |
| `make mismatch` | Thí nghiệm lệch baud (khoảng 3–5 phút) |
| `make twoclock` | Lệch baud giữa uart_tx và uart_rx, gửi liên tiếp |
| `make power` | Đếm số bit đảo trung bình mỗi chu kỳ |

## Cấu trúc thư mục

| Thư mục | Nội dung |
|---|---|
| `rtl/` | Mã thiết kế |
| `tb/` | Testbench |
| `sim/` | Thí nghiệm lệch baud |
| `sw/` | Demo và đo bit đảo |
| `doc/` | Báo cáo và số liệu |

## Sử dụng AI

Nhóm có dùng AI (Claude) để viết RTL, testbench, script và bản nháp báo cáo.
