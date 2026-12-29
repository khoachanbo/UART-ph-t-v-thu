// Phan cung ao: go chu -> uart_tx -> (noi vong) -> uart_rx -> in ra man hinh
#include <iostream>
#include <string>
#include "Vtop.h"
#include "verilated.h"
int main() {
    Vtop d;
    auto step = [&] {
        d.rx = d.tx; d.clk = 0; d.eval(); d.clk = 1; d.eval();
        if (d.rx_valid && !d.frame_error) std::cout << char(d.rx_data);
    };
    d.rst_n = 0; d.tx = 1; for (int i = 0; i < 5; i++) step(); d.rst_n = 1;
    std::cout << "Go mot dong roi Enter (Ctrl+D de thoat)\n";
    std::string line;
    while (std::cout << "gui> ", std::getline(std::cin, line)) {
        std::cout << "nhan: ";
        for (unsigned char c : line) {
            while (d.tx_busy) step();
            d.tx_data = c; d.tx_start = 1; step(); d.tx_start = 0;
        }
        while (d.tx_busy) step();
        for (int i = 0; i < 1000; i++) step();
        std::cout << std::endl;
    }
}
