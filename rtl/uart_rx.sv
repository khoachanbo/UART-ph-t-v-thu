// Bo thu UART 8N1, lay mau OVS lan moi bit (OVS = 16 hoac 8)
module uart_rx #(
    parameter int CLK_HZ = 50_000_000,
    parameter int BAUD   = 115_200,
    parameter int OVS    = 16
) (
    input  logic       clk,
    input  logic       rst_n,        // reset dong bo, muc thap
    input  logic       rx,
    output logic [7:0] rx_data,
    output logic       rx_valid,     // xung 1 clock
    output logic       frame_error   // xung cung luc rx_valid khi stop = 0
);
    typedef enum logic [2:0] {IDLE, START, DATA, STOP, WAIT_HIGH} state_t;

    logic tick;
    baud_gen #(.CLK_HZ(CLK_HZ), .BAUD(BAUD), .OVS(OVS)) u_baud (
        .clk(clk), .rst_n(rst_n), .tick(tick));

    // dong bo tin hieu vao bang 2 flip-flop
    logic rx_meta, rx_sync;
    always_ff @(posedge clk) begin
        if (!rst_n) {rx_sync, rx_meta} <= 2'b11;
        else        {rx_sync, rx_meta} <= {rx_meta, rx};
    end

    localparam [$clog2(OVS)-1:0] MID  = OVS/2 - 1;
    localparam [$clog2(OVS)-1:0] LAST = OVS - 1;

    state_t                 state;
    logic [$clog2(OVS)-1:0] sample_cnt;
    logic [2:0]             bit_idx;
    logic [7:0]             shreg;

    always_ff @(posedge clk) begin
        if (!rst_n) begin
            state <= IDLE; sample_cnt <= '0; bit_idx <= '0; shreg <= '0;
            rx_data <= '0; rx_valid <= 1'b0; frame_error <= 1'b0;
        end else begin
            rx_valid    <= 1'b0;
            frame_error <= 1'b0;
            if (tick) begin
                sample_cnt <= sample_cnt + 1'b1;
                case (state)
                    IDLE: begin
                        sample_cnt <= '0;
                        bit_idx    <= '0;
                        if (!rx_sync) state <= START;
                    end
                    START: if (sample_cnt == MID) begin   // giua start bit
                        sample_cnt <= '0;
                        state      <= rx_sync ? IDLE : DATA;          // nhieu thi bo
                    end
                    DATA: if (sample_cnt == LAST) begin      // giua data bit
                        sample_cnt <= '0;
                        shreg      <= {rx_sync, shreg[7:1]};          // LSB truoc
                        bit_idx    <= bit_idx + 1'b1;
                        if (bit_idx == 3'd7) state <= STOP;
                    end
                    STOP: if (sample_cnt == LAST) begin      // giua stop bit
                        rx_data     <= shreg;
                        rx_valid    <= 1'b1;
                        frame_error <= !rx_sync;
                        state       <= rx_sync ? IDLE : WAIT_HIGH;
                    end
                    WAIT_HIGH: if (rx_sync) state <= IDLE;            // tranh bao loi lap lai
                    default:   state <= IDLE;
                endcase
            end
        end
    end
endmodule
