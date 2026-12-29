// Bo phat UART 8N1. Moi bit dai OVS tick cua baud_gen.
module uart_tx #(
    parameter int CLK_HZ = 50_000_000,
    parameter int BAUD   = 115_200,
    parameter int OVS    = 16
) (
    input  logic       clk,
    input  logic       rst_n,     // reset dong bo, muc thap
    input  logic [7:0] tx_data,
    input  logic       tx_start,  // chi co tac dung khi tx_busy = 0
    output logic       tx_busy,
    output logic       tx
);
    logic tick;
    // giu bo dem baud o 0 khi nghi, de start bit dai dung 1 bit
    baud_gen #(.CLK_HZ(CLK_HZ), .BAUD(BAUD), .OVS(OVS)) u_baud (
        .clk(clk), .rst_n(rst_n && tx_busy), .tick(tick));

    logic [9:0]             frame;    // {stop, data[7:0], start}
    logic [3:0]             bits_left;
    logic [$clog2(OVS)-1:0] tick_cnt;

    localparam [$clog2(OVS)-1:0] LAST = OVS - 1;
    assign tx_busy = (bits_left != 0);
    assign tx      = tx_busy ? frame[0] : 1'b1;

    always_ff @(posedge clk) begin
        if (!rst_n) begin
            frame <= '1; bits_left <= '0; tick_cnt <= '0;
        end else if (!tx_busy) begin
            tick_cnt <= '0;
            if (tx_start) begin
                frame     <= {1'b1, tx_data, 1'b0};
                bits_left <= 4'd10;
            end
        end else if (tick) begin
            if (tick_cnt == LAST) begin
                tick_cnt  <= '0;
                frame     <= {1'b1, frame[9:1]};
                bits_left <= bits_left - 1'b1;
            end else tick_cnt <= tick_cnt + 1'b1;
        end
    end
endmodule
