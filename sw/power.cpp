// Kich ban do cong suat: truyen 1000 byte co dinh, ghi VCD
#include <random>
#include "Vtop.h"
#include "verilated.h"
#include "verilated_vcd_c.h"
int main() {
    Verilated::traceEverOn(true);
    Vtop d; VerilatedVcdC vcd;
    d.trace(&vcd, 99); vcd.open("build/power.vcd");
    std::mt19937 rng(1); vluint64_t t = 0;
    auto step = [&] {
        d.rx = d.tx; d.clk = 0; d.eval(); vcd.dump(t++); d.clk = 1; d.eval(); vcd.dump(t++);
    };
    d.rst_n = 0; d.tx = 1; for (int i = 0; i < 5; i++) step(); d.rst_n = 1;
    for (int n = 0; n < 1000; n++) {
        while (d.tx_busy) step();
        d.tx_data = rng() & 0xFF; d.tx_start = 1; step(); d.tx_start = 0;
    }
    while (d.tx_busy) step();
    for (int i = 0; i < 1000; i++) step();
    vcd.close();
}
