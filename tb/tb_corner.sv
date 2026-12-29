`timescale 1ns/1ps
// Truong hop bien: tx_start luc ban, reset giua luc dang truyen
module tb_corner #(
    parameter int BAUD = 115_200,
    parameter int OVS  = 16
);
    localparam real BIT_NS = 1.0e9 / BAUD;
    logic clk = 0, rst_n = 0, tx_start = 0;
    logic [7:0] tx_data = 0, rx_data;
    logic tx_busy, tx, rx, rx_valid, frame_error;
    assign rx = tx;

    top #(.BAUD(BAUD), .OVS(OVS)) dut (.*);
    always #10 clk = ~clk;

    int got = 0;
    logic [7:0] last;
    always @(posedge clk) if (rx_valid) begin got++; last = rx_data; end

    task automatic start_byte(input logic [7:0] d);
        @(negedge clk); tx_data = d; tx_start = 1;
        @(negedge clk); tx_start = 0;
    endtask

    initial begin
        repeat (5) @(negedge clk); rst_n = 1;

        // 1. tx_start khi dang ban phai bi bo qua
        start_byte(8'h3C);
        #(3 * BIT_NS); start_byte(8'hFF);
        #(15 * BIT_NS);
        if (got != 1 || last !== 8'h3C) $fatal(1, "FAIL start luc ban: got=%0d last=%h", got, last);

        // 2. reset giua frame: ve trang thai nghi, khong sinh byte rac
        start_byte(8'h00);
        #(4 * BIT_NS);
        @(negedge clk); rst_n = 0;
        repeat (3) @(negedge clk);
        if (tx !== 1'b1 || tx_busy || rx_valid) $fatal(1, "FAIL trang thai sau reset");
        rst_n = 1;
        #(12 * BIT_NS);
        if (got != 1) $fatal(1, "FAIL co byte rac sau reset");

        // 3. hoat dong lai binh thuong
        start_byte(8'hA7);
        #(12 * BIT_NS);
        if (got != 2 || last !== 8'hA7) $fatal(1, "FAIL sau reset: got=%0d last=%h", got, last);
        $display("PASS corner baud=%0d ovs=%0d", BAUD, OVS);
        $finish;
    end
endmodule
