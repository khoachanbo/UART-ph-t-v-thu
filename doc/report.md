# Báo cáo đề 6: UART phát và thu (BẢN NHÁP, nhóm phải rà lại)

## 1. Tổng quan
Thiết kế bộ phát, bộ thu UART 8N1 bằng SystemVerilog, clock 50 MHz, 9600 và 115200 baud.
Đã làm: RTL, testbench, demo loopback, thí nghiệm lệch baud, PPA x16/x8.
Chưa làm: FIFO, parity, tự dò baud (mở rộng); OpenSTA; mục tiêu PPA ban đầu.

## 2. Đặc tả
| Ngày | Thay đổi |
|---|---|
| 29/12/2026 | Viết lại bộ phát dùng FSM IDLE/START/DATA/STOP |

### 2.1 Chức năng
Bộ phát và bộ thu UART 8N1 độc lập, chạy đồng thời (song công). Một chế độ hoạt động; baud và số lần lấy mẫu chọn bằng tham số lúc tổng hợp.
- Phát: khi tx_busy = 0 và tx_start = 1 tại cạnh lên clock, chốt tx_data, gửi start (0), 8 bit dữ liệu (bit thấp trước), stop (1).
- Thu: phát hiện mức 0, kiểm lại ở giữa start bit, lấy mẫu giữa mỗi bit, xuất rx_data kèm rx_valid. Không có bắt tay phía nhận: byte sau ghi đè byte trước.

### 2.2 Clock và reset
Một clock 50 MHz, cạnh lên. Reset đồng bộ, tích cực mức thấp; sau reset tx = 1, tx_busy = 0, rx_valid = 0.

### 2.3 Bảng cổng

| Cổng | Hướng | Rộng | Mức tích cực | Ý nghĩa |
|---|---|---|---|---|
| `clk` | vào | 1 | cạnh lên | Clock hệ thống 50 MHz |
| `rst_n` | vào | 1 | mức thấp | Reset đồng bộ |
| `tx_data` | vào | 8 | dữ liệu | Byte cần gửi |
| `tx_start` | vào | 1 | mức cao | Bắt đầu gửi `tx_data`; chỉ có tác dụng khi `tx_busy = 0` |
| `tx_busy` | ra | 1 | mức cao | Đang gửi |
| `tx` | ra | 1 | dữ liệu | Đường truyền nối tiếp, nghỉ ở mức 1 |
| `rx` | vào | 1 | dữ liệu | Đường nhận nối tiếp, bất đồng bộ |
| `rx_data` | ra | 8 | dữ liệu | Byte nhận được |
| `rx_valid` | ra | 1 | mức cao | Xung 1 clock báo đã nhận xong 1 byte |
| `frame_error` | ra | 1 | mức cao | Lên cùng lúc `rx_valid` khi bit stop = 0 |

### 2.4 Tham số
| Tên | Mặc định | Giá trị đã kiểm | Ràng buộc |
|---|---|---|---|
| CLK_HZ | 50000000 | 50000000 | DIV = CLK_HZ / (BAUD × OVS) làm tròn, DIV ≥ 2 |
| BAUD | 115200 | 9600, 115200 | như trên |
| OVS | 16 | 8, 16 | số chẵn |

### 2.5 Giản đồ thời gian
Gửi một byte: xem Hình 4. Một frame dài 10 bit = 10 × OVS × DIV clock (115200, x16: 4320 clock = 86,4 µs). tx xuống 0 sau cạnh clock nhận tx_start. rx_valid dài 1 clock, lên ở giữa bit stop (khoảng 9,5 bit sau cạnh start).

Giản đồ lấy mẫu phía thu (x16):

| Sự kiện | Số tick tính từ lúc phát hiện rx = 0 |
|---|---|
| Kiểm start bit | 8 |
| Lấy mẫu D0 … D7 | 24, 40, …, 136 |
| Lấy mẫu stop, phát rx_valid | 152 |

### 2.6 Trường hợp biên và lỗi
| Tình huống | Cách xử lý |
|---|---|
| Xung 0 ngắn hơn nửa bit | bỏ, về IDLE |
| Bit stop = 0 | rx_valid và frame_error cùng lên; chờ rx = 1 |
| tx_start khi tx_busy = 1 | bỏ qua |
| Reset giữa frame | hủy frame, về trạng thái nghỉ |


Mục tiêu PPA đặt trước thiết kế: nhóm không đặt mục tiêu định lượng trước khi thiết kế. Vì vậy chương 5 chỉ so sánh hai phương án x16 và x8, không đối chiếu với mục tiêu.

## 3. Kiến trúc
### 3.1 Cây phân cấp
```
top
├── uart_tx
│   └── baud_gen
└── uart_rx
    └── baud_gen
```
| Khối | Đường dữ liệu | Điều khiển |
|---|---|---|
| baud_gen | bộ đếm 0 … DIV−1 | xung tick |
| uart_tx | shreg 8 bit | state, tick_cnt, bit_idx |
| uart_rx | rx_meta, rx_sync, shreg, rx_data | state, sample_cnt, bit_idx |
| top | nối cổng TX, RX | không có |

### 3.2 Sơ đồ khối
```mermaid
flowchart LR
  tx_data --> uart_tx --> tx
  rx --> sync[2 flip-flop] --> fsm[uart_rx] --> rx_data
  g1[baud_gen] --> uart_tx
  g2[baud_gen] --> fsm
```
*Hình 1. Sơ đồ khối.*

### 3.3 FSM
FSM thu:
```mermaid
stateDiagram-v2
  IDLE --> START: rx = 0
  START --> DATA: giữa bit, rx = 0
  START --> IDLE: nhiễu
  DATA --> STOP: đủ 8 bit
  STOP --> IDLE: stop = 1
  STOP --> WAIT_HIGH: stop = 0
  WAIT_HIGH --> IDLE: rx = 1
```
*Hình 2. Giản đồ trạng thái bộ thu.*

FSM phát:
```mermaid
stateDiagram-v2
  IDLE --> START: tx_start
  START --> DATA: hết 1 bit
  DATA --> STOP: hết bit 7
  STOP --> IDLE: hết 1 bit
```
*Hình 3. Giản đồ trạng thái bộ phát.*

| FSM | Trạng thái | Điều kiện | Trạng thái kế | Ngõ ra / hành động |
|---|---|---|---|---|
| Phát | IDLE | tx_start = 1 | START | tx = 1; nạp shreg |
| Phát | START | bit_end | DATA | tx = 0 |
| Phát | DATA | bit_end, bit_idx < 7 | DATA | tx = shreg[0]; dịch phải |
| Phát | DATA | bit_end, bit_idx = 7 | STOP | tx = shreg[0] |
| Phát | STOP | bit_end | IDLE | tx = 1 |
| Thu | IDLE | tick, rx = 0 | START | |
| Thu | START | giữa bit, rx = 0 / 1 | DATA / IDLE | |
| Thu | DATA | giữa bit thứ 8 | STOP | dịch rx vào shreg |
| Thu | STOP | giữa bit, rx = 1 / 0 | IDLE / WAIT_HIGH | rx_valid; frame_error nếu rx = 0 |
| Thu | WAIT_HIGH | rx = 1 | IDLE | |

Đường dữ liệu: shreg. Điều khiển: state, tick_cnt, bit_idx.
### 3.4 Quyết định thiết kế
- Đồng bộ rx bằng 2 flip-flop để giảm xác suất metastability.
- Sau lỗi khung, chờ rx = 1 để không báo lỗi lặp lại.
- Mỗi chiều một baud_gen để TX và RX hoạt động độc lập.

Quyết định: baud_gen của TX bị giữ reset khi nghỉ để start bit dài đúng 1 bit; DIV làm tròn gần nhất.

## 4. Kiểm chứng
| Tính năng | Ca kiểm thử | Cách kiểm |
|---|---|---|
| Nhận đủ giá trị, liên tiếp | tb_uart_rx: 256 byte không nghỉ | hàng đợi mong đợi |
| Lỗi khung | stop = 0 | cờ frame_error |
| Nhiễu | xung 0,4 bit | không có byte dư |
| Phục hồi | byte 0x5A sau lỗi | so dữ liệu |
| TX + RX | tb_loopback: 256 byte | so thứ tự |
| tx_start lúc bận | tb_corner | chỉ nhận 1 byte đúng |
| Reset giữa frame | tb_corner | tx = 1, không có byte rác, gửi lại đúng |
| Đường truyền bị kéo xuống 0 lâu | tb_rx_break: giữ rx = 0 suốt 30 bit | chỉ báo lỗi khung 1 lần, sau đó nhận đúng 0x3C |
| Byte và khoảng nghỉ ngẫu nhiên | tb_rx_random: 200 byte, nghỉ 0 đến 20 µs | byte nhận bằng byte đã gửi, không báo lỗi khung |

Assertion: tx nghỉ ở mức 1; rx_valid dài 1 clock; frame_error chỉ đi cùng rx_valid.
Kết quả: 20/20 cấu hình PASS. Mô hình vàng là hàng đợi / dãy số trong testbench.
![Hình 4. Dạng sóng gửi byte 0x48](waveform.png)

*Hình 4. Gửi byte 0x48: start = 0, dữ liệu bit thấp trước, stop = 1; rx_valid lên ở giữa bit stop.*

Kiểm tra khả năng bắt lỗi của tb_rx_break: cố ý sửa uart_rx để sau lỗi khung về thẳng IDLE, bỏ qua WAIT_HIGH. Test báo `FAIL break: got=3 loi=3`. Bộ thu hỏng coi mức 0 kéo dài là start mới, cứ khoảng 9,5 bit lại báo lỗi một lần, nên trong 30 bit báo 3 lần. Trả lại code gốc thì test PASS.

tb_rx_random gửi 200 byte ngẫu nhiên, nghỉ ngẫu nhiên giữa các byte, rồi so byte nhận với byte đã gửi. Test này cần thiết vì tb_rx_break chỉ gửi 0x3C, là số đảo ngược bit vẫn như cũ, nên không phát hiện được bộ thu ghép ngược bit. Khi cố ý sửa bộ thu ghép ngược, tb_rx_random báo `FAIL n=1 gui=c4 nhan=23`.

### 4.1 Môi trường testbench và mô hình vàng
```mermaid
flowchart LR
  subgraph TB[Testbench]
    gen[Tạo kích thích]
    gold[Mô hình vàng: byte đã gửi]
    cmp{So sánh}
    asr[Assertion]
    kq[PASS hoặc FAIL]
  end
  subgraph DUT[Mạch cần kiểm]
    tx[uart_tx]
    rx[uart_rx]
  end
  gen -->|"tx_data, tx_start"| tx
  tx -->|"tx nối vào rx"| rx
  gen -->|"rx, không qua uart_tx"| rx
  gen --> gold
  gold --> cmp
  rx -->|"rx_data, rx_valid, frame_error"| cmp
  DUT --> asr
  cmp --> kq
  asr --> kq
```
*Hình 5. Môi trường testbench. Mỗi test chỉ dùng một trong hai đường vào uart_rx.*

| Testbench | Đường vào uart_rx | Mô hình vàng |
|---|---|---|
| tb_uart_rx | testbench tự tạo rx | hàng đợi `expected` gồm byte và cờ lỗi khung |
| tb_loopback | qua uart_tx | dãy 0, 1, …, 255 theo thứ tự gửi |
| tb_corner | qua uart_tx | byte cố định 0x3C, 0xA7 |
| tb_rx_break | testbench tự tạo rx | số byte, số lỗi mong đợi và byte 0x3C |
| tb_rx_random | testbench tự tạo rx | byte ngẫu nhiên lưu trong biến `b` |

Assertion chỉ có trong tb_loopback.

### 4.2 Trạng thái biên đã đi qua
Cách đo: thêm tạm lệnh in mỗi lần FSM đổi trạng thái vào bản sao của RTL, chạy cả 5 testbench ở 115200 baud, x16 và x8. Hai kiểu lấy mẫu cho cùng kết quả. Lệnh in này không có trong RTL nộp.

| FSM | Chuyển trạng thái | Khi nào xảy ra | Test đi qua |
|---|---|---|---|
| Thu | IDLE → START → DATA → STOP → IDLE | nhận một byte đúng | cả 5 test |
| Thu | START → IDLE | xung nhiễu ngắn hơn nửa bit | tb_uart_rx |
| Thu | STOP → WAIT_HIGH → IDLE | bit stop = 0, chờ đường lên 1 | tb_uart_rx, tb_rx_break |
| Thu | DATA → IDLE | reset giữa frame | tb_corner |
| Phát | IDLE → START → DATA → STOP → IDLE | gửi một byte | tb_loopback, tb_corner |
| Phát | DATA → IDLE | reset giữa frame | tb_corner |

Mọi chuyển trạng thái trong Hình 2 và Hình 3 đều được đi qua ít nhất một lần. Biên dữ liệu 0x00 và 0xFF nằm trong 256 giá trị của tb_uart_rx và tb_loopback.
Chưa kiểm: reset khi FSM đang ở START, STOP hoặc WAIT_HIGH.

## 5. Tổng hợp và PPA
Kịch bản trong `make synth` (Yosys: `synth -flatten -top top`, `ltp -noff`, `dfflibmap -liberty sky130.lib`, `abc -liberty sky130.lib`, `stat -liberty sky130.lib`). Thư viện: `sky130_fd_sc_hd__tt_025C_1v80.lib` (OpenROAD-flow-scripts / Volare SKY130 PDK).

Kịch bản đo công suất trong `make power`: truyền cố định 1000 byte (seed `mt19937 rng(1)`) qua loopback `tx → rx`, lưu VCD và dùng `sw/toggles.py` đếm số bit đảo trung bình mỗi chu kỳ (bỏ qua `clk` và tham số 32-bit).

| Phương án | Diện tích (µm²) | Số cell | Flip-flop | Độ sâu logic | Baud tối đa ở 50 MHz | Bit đảo/chu kỳ | Biên chịu lệch (`twoclock`) |
|---|---|---|---|---|---|---|---|
| x16 | 2369,77 | 254 | 59 | 9 | 3,125 Mbaud | 4,17 (4,1693) | -5,0% đến +4,5% |
| x8 | 2341,00 | 250 | 59 | 9 | 6,25 Mbaud | 4,10 (4,0971) | -5,0% đến +3,5% |

Phân tích đánh đổi:
- **Diện tích & Flip-flop:** x8 nhỏ hơn x16 khoảng 28,78 µm² (~1,2%) và ít hơn 4 cell. Tổng flip-flop giữ nguyên 59 vì x8 giảm 1 bit ở `tick_cnt` và `sample_cnt` (-2 FF), nhưng ở 115200 baud giá trị `DIV` tăng từ 27 (5 bit) lên 54 (6 bit) nên mỗi `baud_gen` thêm 1 bit (+2 FF).
- **Hiệu năng:** với clock 50 MHz, baud tối đa là `CLK_HZ / OVS` nên x8 đạt 6,25 Mbaud (gấp đôi x16). Độ sâu logic trước ánh xạ cell đều là 9.
- **Công suất động:** x8 giảm ~1,7% bit đảo/chu kỳ (4,0971 so với 4,1693) nhờ bộ đếm lấy mẫu ít bit hơn và xung `tick` thưa gấp đôi.
- **Chịu lệch baud:** x16 rộng hơn x8 khoảng 1,0% về phía phát nhanh (+4,5% so với +3,5% ở `twoclock`; +5,0% so với +4,0% ở `mismatch`) do sai số lượng tử dò start bit tối đa là `1/OVS` bit.
- **Khuyến nghị:** ở 9600–115200 baud nên chọn **x16** (tốn thêm rất ít diện tích/công suất nhưng biên lệch baud an toàn hơn); chỉ chọn **x8** khi cần baud > 3,125 Mbaud.

Giới hạn phép đo: độ sâu logic (`ltp -noff`) lấy trước khi ánh xạ cell; chưa chạy OpenSTA.

## 6. Thí nghiệm lệch baud
### 6.1 uart_tx và uart_rx hai clock, gửi liên tiếp (kết quả chính)
`make twoclock`: hai mô hình RTL, mỗi bên một clock lệch nhau -6% đến +6%, bước 0,5%, 10000 byte liên tiếp mỗi mức. Dương = bên phát nhanh hơn. Hai bên cùng DIV nên sai số bộ chia triệt tiêu.

| OVS | Không lỗi trong khoảng | Diện tích (µm²) | Bit đảo/chu kỳ |
|---|---|---|---|
| 16 | -5,0% đến +4,5% | 2369,8 | 4,17 |
| 8 | -5,0% đến +3,5% | 2341,0 | 4,10 |

Lý thuyết: mẫu stop ở 9,5 bit sau khi phát hiện start, trễ tối đa 1 tick. Phía phát nhanh: ngưỡng khoảng +4,5% (x16), +3,8% (x8). Phía phát chậm: khoảng -5,3%. Khớp số đo. Khi đã sai, gửi liên tiếp làm mất đồng bộ nhiều byte nên tỉ lệ lỗi tăng vọt.
![Tỉ lệ byte sai hai clock](twoclock.png)

*Hình 6. Tỉ lệ byte sai theo độ lệch baud trong thí nghiệm hai clock (uart_tx → uart_rx gửi liên tiếp, 10000 byte/mức).*

Số liệu: twoclock_16.csv, twoclock_8.csv.

### 6.2 Đo bổ sung: bên phát lý tưởng, chấm từng byte
Cách làm: bên phát lý tưởng viết bằng C++ (không phải uart_tx) đưa vào uart_rx, 115200 baud, lệch -6% đến +6%, bước 0,5%, 10000 byte mỗi mức, pha ngẫu nhiên. Ngay sau bit stop, đường truyền xuống 0 trong 1 bit như start của byte kế (trường hợp gửi liên tiếp), sau đó nghỉ ít nhất 13 bit để các byte độc lập nhau. Dương = bên phát nhanh hơn.

![Tỉ lệ byte sai](mismatch.png)

*Hình 7. Tỉ lệ byte sai theo độ lệch baud (bên phát lý tưởng).*

| OVS | Không lỗi trong khoảng | Sai tại -5% | Sai tại +5% | Sai tại +6% |
|---|---|---|---|---|
| 16 | -4,5% đến +5,0% | 14,19% | 0% | 100% |
| 8 | -4,5% đến +4,0% | 7,34% | 45,77% | 100% |

Lý thuyết: DIV nguyên làm bit phía thu dài 432 clock thay vì 434,03 (nhanh 0,47%) ở cả hai OVS. Điểm phát hiện start trễ tối đa 1 tick (cộng 2 clock đồng bộ).
- Phát chậm: mẫu stop (9,5 bit thu) phải sau khi bit 7 kết thúc, ngưỡng khoảng -4,9%.
- Phát nhanh: mẫu stop phải trước khi start kế tiếp bắt đầu (10 bit phát). Trễ phát hiện start càng lớn thì ngưỡng càng thấp: bắt đầu sai ở khoảng +5,0% (x16), +4,3% (x8), sai toàn bộ từ khoảng +5,7%. Khớp số đo.

Số liệu: mismatch_16.csv, mismatch_8.csv.

Sai số bộ chia ở 9600: x16 (DIV 326) -0,15%; x8 (DIV 651) +0,01%.

## 7. Phần cứng ảo và hướng dẫn chạy
### 7.1 Kiến trúc phần cứng ảo
`sw/demo.cpp` bao quanh mô hình Verilator `Vtop`, chỉ nối vào các cổng ngoài của `top` (`tx → rx` thực hiện bằng `d.rx = d.tx`), không truy cập tín hiệu nội bộ.

### 7.2 Cách chạy trên Ubuntu 24.04 / WSL2 mới cài
```sh
sudo apt update
sudo apt install -y verilator iverilog gtkwave yosys build-essential curl python3-numpy python3-matplotlib
git clone https://github.com/khoachanbo/UART-ph-t-v-thu.git
cd UART-ph-t-v-thu
make sim              # 20 cấu hình testbench
make demo             # Demo loopback x16 (Ctrl+D để thoát)
OVS=8 make demo       # Demo loopback x8
make synth            # Tổng hợp Yosys SKY130 (có thể truyền LIB=/duong/dan/sky130.lib)
make power            # Đo bit đảo/chu kỳ
python3 sim/plot.py   # Vẽ lại doc/twoclock.png và doc/mismatch.png
```

### 7.3 Ảnh chụp demo
![Demo x16](demo_x16.png)

*Hình 8. Phần cứng ảo UART loopback chế độ x16 (`make demo`).*

![Demo x8 và kết quả synth/power](demo_x8.jpg)

*Hình 9. Phần cứng ảo x8 (`OVS=8 make demo`) cùng kết quả kiểm chứng `make synth` và `make power`.*

## 8. Nhật ký lỗi
| Hiện tượng | Phát hiện | Nguyên nhân | Sửa | Commit |
|---|---|---|---|---|
| make sim báo "up to date" | chạy trên máy nhóm | trùng tên thư mục sim/ | thêm .PHONY | 778abe3 |
| Yosys báo lỗi cú pháp | make synth | Yosys không đọc ép kiểu int'() | dùng localparam có độ rộng | 3327a47 |
| make demo không tìm thấy demo.cpp | make demo | đường dẫn tương đối | dùng $(CURDIR) | 3327a47 |
| Bảng 6.2 và hình lệch baud không khớp file số liệu | đo lại đủ 25 mức, so với bảng | bảng và hình còn số cũ, không khớp chương trình đo hiện tại; mismatch_8.csv chỉ có 4/25 mức | cập nhật bảng, hình, lý thuyết và file csv | 406bfd5 |
| tb_rx_random không biên dịch được | biên dịch bằng Verilator | bản Verilator đang dùng không nhận $urandom_range đặt trong #( ) | lưu số ngẫu nhiên vào biến nghi rồi mới chờ | a791057 |
| Cố ý phá uart_rx mà tb_rx_break vẫn PASS | kết quả khác dự đoán | lệnh chạy giấu thông báo của Verilator nên không biết đang chạy bản nào | xem git diff, xóa bản build cũ, chỉ chạy khi biên dịch thành công | không đổi mã |

## 9. Sử dụng AI
Dùng Claude viết RTL, testbench, script, demo và bản nháp này.

AI đã sai:
- Thiếu .PHONY (phát hiện khi chạy make sim).
- Viết cú pháp Yosys không đọc được (make synth).
- Mẫu testbench ngẫu nhiên do AI đưa ra không biên dịch được; phát hiện khi biên dịch bằng Verilator, sửa trước khi đưa vào repo.
- Lệnh chạy thử do AI đưa ra giấu thông báo lỗi, làm một lần phá thử uart_rx vẫn báo PASS; phát hiện vì kết quả khác dự đoán của tb_rx_break.
- Bảng 6.2 trong bản nháp là số cũ; phát hiện khi đo lại bằng chương trình của make mismatch.

## 10. Phân công
| Thành viên | MSSV | Vai | Việc chính | Tỉ lệ |
|---|---|---|---|---|
| Nguyễn Anh Khoa | 77482403516 | Thiết kế | Phụ trách rtl/, chương 2 và 3. Mã và bản nháp do AI (Claude) viết, thành viên rà soát | (điền) |
| Nguyễn Ngọc Thiên Nhật | 77482403194 | Kiểm chứng | Thêm test đường truyền bị kéo xuống 0 (tb_rx_break) và test byte, khoảng nghỉ ngẫu nhiên (tb_rx_random), đều có dùng AI, và phần kiểm chứng tương ứng trong báo cáo | (điền) |
| Nguyễn Quốc Thắng | 77482403206 | Tích hợp | Kiểm chứng chạy toàn bộ flow (`make sim`, `make demo` x16/x8, `make synth`, `make power`); cập nhật `sim/plot.py` vẽ `twoclock.png` và `mismatch.png`; hoàn thiện phân tích PPA (chương 5), hướng dẫn & ảnh chụp demo (chương 7), rà soát báo cáo | (điền) |

## 11. Kết luận và hướng phát triển
Đáp ứng chức năng chính; x16 chịu lệch baud rộng hơn, x8 cho baud tối đa gấp đôi. Hướng tiếp: FIFO, parity, bỏ phiếu đa số 3 mẫu.

## 12. Tài liệu tham khảo
1. Vinh Ngo, "Đề tài đồ án: Thiết kế RTL với SystemVerilog", 31/10/2026.
2. Công cụ: Verilator (mô phỏng), Yosys (tổng hợp), Volare (tải PDK).
3. SkyWater SKY130 PDK, thư viện sky130_fd_sc_hd, góc tt 025C 1v80.
