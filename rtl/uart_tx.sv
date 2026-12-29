// Bo phat UART 8N1. FSM: IDLE -> START -> DATA -> STOP. Moi bit dai OVS tick.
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
    typedef enum logic [1:0] {IDLE, START, DATA, STOP} state_t;
    localparam [$clog2(OVS)-1:0] LAST = OVS - 1;

    state_t                 state;
    logic [$clog2(OVS)-1:0] tick_cnt;
    logic [2:0]             bit_idx;
    logic [7:0]             shreg;
    logic                   tick, bit_end;

    assign tx_busy = (state != IDLE);
    assign bit_end = tick && (tick_cnt == LAST);   // het 1 bit

    // giu bo dem baud o 0 khi nghi, de start bit dai dung 1 bit
    baud_gen #(.CLK_HZ(CLK_HZ), .BAUD(BAUD), .OVS(OVS)) u_baud (
        .clk(clk), .rst_n(rst_n && tx_busy), .tick(tick));

    always_comb begin
        case (state)
            START:   tx = 1'b0;
            DATA:    tx = shreg[0];      // LSB truoc
            default: tx = 1'b1;          // IDLE va STOP
        endcase
    end

    always_ff @(posedge clk) begin
        if (!rst_n) begin
            state <= IDLE; tick_cnt <= '0; bit_idx <= '0; shreg <= '0;
        end else begin
            if (state == IDLE) tick_cnt <= '0;
            else if (tick)     tick_cnt <= bit_end ? '0 : tick_cnt + 1'b1;

            case (state)
                IDLE: if (tx_start) begin
                    shreg   <= tx_data;
                    bit_idx <= '0;
                    state   <= START;
                end
                START: if (bit_end) state <= DATA;
                DATA: if (bit_end) begin
                    shreg   <= {1'b0, shreg[7:1]};
                    bit_idx <= bit_idx + 1'b1;
                    if (bit_idx == 3'd7) state <= STOP;
                end
                STOP: if (bit_end) state <= IDLE;
                default: state <= IDLE;
            endcase
        end
    end
endmodule
