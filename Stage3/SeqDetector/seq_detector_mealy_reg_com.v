`timescale 1ns/1ps
`default_nettype none

//Alternative sequence detector design to verify that the testbench is a black box.

module seq_detector_mealy_reg_com(input wire clk, input wire reset, input wire din, output wire detected);

reg [2:0] shift_register;

always @(posedge clk) begin

    // register
    if(reset) begin
        shift_register <= 0;
    end
    else begin
        shift_register <= {shift_register[1:0], din};
    end

end

//comparator
assign detected = (shift_register == 3'b101 && din == 1 & !reset);

endmodule

`default_nettype wire