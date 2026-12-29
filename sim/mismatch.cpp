// Ben phat ly tuong (C++) co baud lech, dua thang vao uart_rx
#include <cstdio>
#include <random>
#include "Vuart_rx.h"
#include "verilated.h"
#ifndef OVS
#define OVS 16
#endif
int main() {
    const double CLK = 50e6, BAUD = 115200;
    const int N = 10000;
    for (int k = -12; k <= 12; k++) {
        double off = k * 0.5;                              // phan tram
        double bit = CLK / (BAUD * (1 + off / 100));       // so clock moi bit phat
        Vuart_rx d;
        std::mt19937 rng(1);
        auto step = [&] { d.clk = 0; d.eval(); d.clk = 1; d.eval(); };
        d.rx = 1; d.rst_n = 0; for (int i = 0; i < 5; i++) step(); d.rst_n = 1;
        int bad = 0;
        for (int n = 0; n < N; n++) {
            int byte = rng() & 0xFF, frame = (1 << 9) | (byte << 1);
            double phase = (rng() % 1000) / 1000.0;
            int valid = 0; bool ok = false;
            auto run = [&](int level) {
                d.rx = level; step();
                // chi cham byte dau tien nhan duoc
                if (d.rx_valid && !valid++) ok = !d.frame_error && d.rx_data == byte;
            };
            for (long c = 0; c + phase < 10 * bit; c++) run((frame >> int((c + phase) / bit)) & 1);
            // ngay sau stop la start cua byte ke tiep (xau nhat: gui lien tiep)
            for (int c = 0; c < int(bit); c++) run(0);
            int gap = int(13 * bit) + rng() % 500;         // nghi de cac byte doc lap
            for (int c = 0; c < gap; c++) run(1);
            if (!valid || !ok) bad++;
        }
        printf("%d,%.1f,%.4f\n", OVS, off, 100.0 * bad / N);
        fflush(stdout);
    }
}
