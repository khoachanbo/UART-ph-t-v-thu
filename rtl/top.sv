// Top: bo phat va bo thu doc lap; phan cung ao noi vong tx -> rx ben ngoai
module top #(
    parameter int CLK_HZ = 50_000_000,
    parameter int BAUD   = 115_200,
    parameter int OVS    = 16
) (
    input  logic       clk,
    input  logic       rst_n,
    input  logic [7:0] tx_data,
    input  logic       tx_start,
    output logic       tx_busy,
    output logic       tx,
    input  logic       rx,
    output logic [7:0] rx_data,
    output logic       rx_valid,
    output logic       frame_error
);
    uart_tx #(.CLK_HZ(CLK_HZ), .BAUD(BAUD), .OVS(OVS)) u_tx (.*);
    uart_rx #(.CLK_HZ(CLK_HZ), .BAUD(BAUD), .OVS(OVS)) u_rx (.*);
endmodule
