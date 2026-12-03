`timescale 1ns/1ps
`default_nettype none

module seq_detector_mealy(input wire clk, input wire reset, input wire din, output wire detected);

reg [1:0] state;

localparam [1:0] START = 0;
localparam [1:0] STATE_1 = 1;
localparam [1:0] STATE_10 = 2;
localparam [1:0] STATE_101 = 3;

always @(posedge clk) begin
    if(reset) begin
        state <= START;
    end

    else begin
        case(state)
            START: state <= (din == 0) ? START : STATE_1;

            STATE_1: state <= (din == 0) ? STATE_10 : STATE_1;

            STATE_10: state <= (din == 0) ? START : STATE_101;

            STATE_101: state <= (din == 0) ? STATE_10 : STATE_1;

            default: state <= START;
        endcase
    end
end

assign detected = (state == STATE_101 && din == 1 && !reset);

endmodule

`default_nettype wire