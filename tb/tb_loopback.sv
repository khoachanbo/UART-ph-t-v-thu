`timescale 1ns/1ps
module tb_loopback #(
    parameter int BAUD = 115_200,
    parameter int OVS  = 16
);
    logic clk = 0, rst_n = 0, tx_start = 0;
    logic [7:0] tx_data = 0, rx_data;
    logic tx_busy, tx, rx, rx_valid, frame_error;
    assign rx = tx;

    top #(.BAUD(BAUD), .OVS(OVS)) dut (.*);
    always #10 clk = ~clk;

    int sent = 0, got = 0;
    always @(posedge clk) if (rx_valid) begin
        if (rx_data !== 8'(got) || frame_error) $fatal(1, "LOI byte %0d: %h", got, rx_data);
        got++;
    end

    // assertion: duong truyen nghi o muc 1; rx_valid chi dai 1 clock
    logic valid_d = 0;
    always @(posedge clk) if (rst_n) begin
        assert (tx_busy || tx) else $fatal(1, "tx khong nghi o muc 1");
        assert (!(rx_valid && valid_d)) else $fatal(1, "rx_valid dai hon 1 clock");
        assert (!frame_error || rx_valid) else $fatal(1, "frame_error le");
        valid_d <= rx_valid;
    end

    initial begin
        repeat (5) @(negedge clk);
        rst_n = 1;
        for (sent = 0; sent < 256; sent++) begin
            while (tx_busy) @(negedge clk);
            tx_data = 8'(sent); tx_start = 1;      // gui ngay khi ranh
            @(negedge clk); tx_start = 0;
        end
        while (tx_busy) @(negedge clk);
        repeat (2000) @(negedge clk);
        if (got != 256) $fatal(1, "FAIL: chi nhan %0d byte", got);
        $display("PASS loopback baud=%0d ovs=%0d: 256 byte", BAUD, OVS);
        $finish;
    end

    initial begin #500_000_000; $fatal(1, "timeout"); end
endmodule
