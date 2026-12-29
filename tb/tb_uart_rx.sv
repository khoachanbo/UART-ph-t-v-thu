`timescale 1ns/1ps
module tb_uart_rx #(
    parameter int BAUD = 115_200,
    parameter int OVS  = 16
);
    localparam int  CLK_HZ = 50_000_000;
    localparam real BIT_NS = 1.0e9 / BAUD;   // thoi gian bit ly tuong

    logic clk = 0, rst_n = 0, rx = 1;
    logic [7:0] rx_data;
    logic rx_valid, frame_error;

    uart_rx #(.CLK_HZ(CLK_HZ), .BAUD(BAUD), .OVS(OVS)) dut (.*);

    always #10 clk = ~clk;

    logic [8:0] expected[$];                 // {loi_khung, du_lieu}
    int errors = 0, received = 0;

    always @(posedge clk) if (rx_valid) begin
        received++;
        if (expected.size() == 0) begin
            errors++; $display("LOI: nhan du byte %h", rx_data);
        end else begin
            logic [8:0] e;
            e = expected.pop_front();
            if ({frame_error, rx_data} !== e) begin
                errors++; $display("LOI: nhan %h, mong doi %h", {frame_error, rx_data}, e);
            end
        end
    end

    task automatic send(input logic [7:0] d, input logic stop);
        expected.push_back({~stop, d});
        rx = 0; #(BIT_NS);
        for (int i = 0; i < 8; i++) begin rx = d[i]; #(BIT_NS); end
        rx = stop; #(BIT_NS);
        rx = 1;
    endtask

    initial begin
        repeat (5) @(posedge clk);
        rst_n = 1;
        #(2 * BIT_NS);
        for (int i = 0; i < 256; i++) send(8'(i), 1'b1);   // lien tiep, khong nghi
        #(2 * BIT_NS);
        send(8'hA5, 1'b0);                                 // loi khung
        #(2 * BIT_NS);
        rx = 0; #(0.4 * BIT_NS); rx = 1;                   // nhieu ngan hon nua bit
        #(12 * BIT_NS);
        send(8'h5A, 1'b1);                                 // phai hoi phuc
        #(2 * BIT_NS);
        if (errors == 0 && expected.size() == 0 && received == 258)
            $display("PASS baud=%0d ovs=%0d: %0d byte", BAUD, OVS, received);
        else
            $fatal(1, "FAIL baud=%0d ovs=%0d: loi=%0d nhan=%0d", BAUD, OVS, errors, received);
        $finish;
    end
endmodule
