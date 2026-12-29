// Tao xung tick 1 clock, tan so = BAUD * OVS
module baud_gen #(
    parameter int CLK_HZ = 50_000_000,
    parameter int BAUD   = 115_200,
    parameter int OVS    = 16
) (
    input  logic clk,
    input  logic rst_n,
    output logic tick
);
    // lam tron ve so nguyen gan nhat
    localparam int DIV = (CLK_HZ + (BAUD * OVS) / 2) / (BAUD * OVS);

    logic [$clog2(DIV)-1:0] cnt;

    localparam [$clog2(DIV)-1:0] LAST = DIV - 1;
    assign tick = (cnt == LAST);

    always_ff @(posedge clk) begin
        if (!rst_n || tick) cnt <= '0;
        else                cnt <= cnt + 1'b1;
    end
endmodule
