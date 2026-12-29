// uart_tx va uart_rx that, moi ben mot clock rieng; gui lien tiep khong nghi
#include <cstdio>
#include <random>
#include <vector>
#include "Vtop.h"
#include "verilated.h"
#ifndef OVS
#define OVS 16
#endif
int main() {
    const int N = 10000;
    for (int k = -12; k <= 12; k++) {
        double off = k * 0.5;                        // phan tram, duong = ben phat nhanh
        double Ttx = 1.0 / (1 + off / 100), Trx = 1.0;
        Vtop t, r;                                   // t: chi dung phan phat, r: chi dung phan thu
        std::mt19937 rng(1);
        std::vector<int> data; std::vector<double> start;
        std::vector<char> ok(N, 0);
        auto edge = [](Vtop &d) { d.clk = 0; d.eval(); d.clk = 1; d.eval(); };
        t.rst_n = r.rst_n = 0; t.rx = r.rx = 1;
        for (int i = 0; i < 5; i++) { edge(t); edge(r); }
        t.rst_n = r.rst_n = 1;
        double nt = 0, nr = 0.3, bit = 434.0 / (1 + off / 100), end = 0;
        while ((int)data.size() < N || nr < end) {
            if (nt <= nr) {                          // canh clock ben phat
                t.tx_start = !t.tx_busy && (int)data.size() < N;
                if (t.tx_start) {
                    t.tx_data = rng() & 0xFF;
                    data.push_back(t.tx_data); start.push_back(nt); end = nt + 14 * bit;
                }
                edge(t); nt += Ttx;
            } else {                                 // canh clock ben thu
                r.rx = t.tx; edge(r);
                if (r.rx_valid) {                    // gan vao frame bat dau truoc do it nhat 5 bit
                    int i = (int)data.size() - 1;
                    while (i >= 0 && start[i] > nr - 5 * bit) i--;
                    if (i >= 0 && !r.frame_error && r.rx_data == data[i]) ok[i] = 1;
                }
                nr += Trx;
            }
        }
        int bad = 0; for (char c : ok) bad += !c;
        printf("%d,%.1f,%.4f\n", OVS, off, 100.0 * bad / N);
        fflush(stdout);
    }
}
