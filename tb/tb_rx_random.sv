`timescale 1ns/1ps
// Gui 200 byte ngau nhien, nghi ngau nhien
module tb_rx_random #(
    parameter int BAUD = 115_200,
    parameter int OVS  = 16
);
    localparam real BIT_NS = 1.0e9 / BAUD;

    logic clk = 0, rst_n = 0, rx = 1;
    logic [7:0] rx_data;
    logic rx_valid, frame_error;

    uart_rx #(.BAUD(BAUD), .OVS(OVS)) dut (.*);
    int got = 0, loi = 0, nghi;
    logic [7:0] last, b;
    always #10 clk = ~clk;

    always @(posedge clk) if (rx_valid) begin
        got++;
        last = rx_data;
        if (frame_error) loi++;
    end

    initial begin
        repeat (5) @(posedge clk);
        rst_n = 1;
        #(2 * BIT_NS);

        for (int n = 1; n <= 200; n++) begin      // lam 200 lan
            b = 8'($urandom_range(0, 255));       // chon dai 1 byte
            rx = 0; #(BIT_NS);                    // start: xuong 0
            for (int i = 0; i < 8; i++) begin
                rx = b[i]; #(BIT_NS);             // tung bit cua byte
            end
            rx = 1; #(BIT_NS);                    // stop: ve 1
            if (got != n || loi != 0 || last !== b)
                $fatal(1, "FAIL n=%0d gui=%h nhan=%h", n, b, last);
            nghi = $urandom_range(0, 20000);      // nghi ngau nhien
            #(nghi);
        end

        $display("PASS random baud=%0d ovs=%0d", BAUD, OVS);
        $finish;
    end
endmodule
