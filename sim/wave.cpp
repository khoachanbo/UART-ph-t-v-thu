#include <cstdio>
#include "Vtop.h"
#include "verilated.h"
int main(){ Vtop d; auto s=[&]{d.rx=d.tx;d.clk=0;d.eval();d.clk=1;d.eval();};
 d.rst_n=0;d.tx=1;for(int i=0;i<5;i++)s();d.rst_n=1;
 for(int c=0;c<5200;c++){ d.tx_start=(c==300); d.tx_data=0x48; s();
  printf("%d,%d,%d,%d\n",c,d.tx,d.tx_busy,d.rx_valid);} }
