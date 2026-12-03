`timescale 1ns/1ps
`default_nettype none

//Broken design to test the testbench. This one holds the state during reset.

module seq_detector_mealy(input wire clk, input wire reset, input wire din, output reg detected);

reg [1:0] state;

localparam [2:0] START = 0;
localparam [2:0] STATE_1 = 1;
localparam [2:0] STATE_10 = 2;
localparam [2:0] STATE_101 = 3;

always @(posedge clk) begin
    if(reset) begin
        state <= state;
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

always @(*) begin
    if(reset) begin
        detected = 0;
    end

    else begin
        if (state == STATE_101 && din == 1) begin
            detected = 1;
        end
        else begin
            detected = 0;
        end
    end
end
endmodule

`default_nettype wire