`timescale 1ns/1ps
// Duong truyen bi keo xuong 0 that lau: chi duoc bao loi khung 1 lan
module tb_rx_break #(
    parameter int BAUD = 115_200,
    parameter int OVS  = 16
);
    localparam real BIT_NS = 1.0e9 / BAUD;
    localparam logic [7:0] BYTE_THU = 8'h3C;

    logic clk = 0, rst_n = 0, rx = 1;
    logic [7:0] rx_data;
    logic rx_valid, frame_error;

    uart_rx #(.BAUD(BAUD), .OVS(OVS)) dut (.*);
    always #10 clk = ~clk;

    int got = 0, loi = 0;
    logic [7:0] last;
    always @(posedge clk) if (rx_valid) begin
        got++;
        last = rx_data;
        if (frame_error) loi++;
    end

    initial begin
        repeat (5) @(posedge clk);
        rst_n = 1;
        #(2 * BIT_NS);

        rx = 0; #(30 * BIT_NS);
        rx = 1; #(2 * BIT_NS);
        if (got != 1 || loi != 1) $fatal(1, "FAIL break: got=%0d loi=%0d", got, loi);

        rx = 0; #(BIT_NS);
        for (int i = 0; i < 8; i++) begin
            rx = BYTE_THU[i]; #(BIT_NS);
        end
        rx = 1; #(2 * BIT_NS);
        if (got != 2 || loi != 1 || last !== BYTE_THU) $fatal(1, "FAIL hoi phuc: got=%0d last=%h", got, last);

        $display("PASS break baud=%0d ovs=%0d", BAUD, OVS);
        $finish;
    end
endmodule
