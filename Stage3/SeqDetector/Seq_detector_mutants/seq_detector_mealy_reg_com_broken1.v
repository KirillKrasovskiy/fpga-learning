`timescale 1ns/1ps
`default_nettype none

//broken register comparator design. This one assigns detected at a wrong state.

module seq_detector_mealy_reg_com(input wire clk, input wire reset, input wire din, output wire detected);

reg [2:0] shift_register = 0;

always @(posedge clk) begin

    // register
    if(reset) begin
        shift_register = 0;
    end
    else begin
        shift_register[0] <= din;
        shift_register[1] <= shift_register[0];
        shift_register[2] <= shift_register[1];
    end

end

//comparator
assign detected = (shift_register == 3'b111 & din == 1 & !reset);

endmodule

`default_nettype wire