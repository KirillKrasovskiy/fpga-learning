`timescale 1ns/1ps
`default_nettype none

//Broken copy v1 to test the testbench. Detected comes 1 cycle too late.

module seq_detector_moore (input wire clk, input wire reset, input wire din, output reg detected = 0);

reg [2:0] state = 0;

always @(posedge clk) begin

if(reset) begin
    state <= 0;
    detected <= 0;
end

else begin
    detected <= 0;
    //Start
    if (state == 0) begin
        if (din == 1) begin
            state <= 1;
        end
    end
    // 1
    else if (state == 1) begin
        if (din == 0) begin
            state <= 2;
        end
    end
    // 10
    else if (state == 2) begin
        if(din == 0) begin
            state <= 0;
        end
        else begin
            state <= 3;
        end
    end
    // 101
    else if (state == 3) begin
        if(din == 0) begin
            state <= 2;
        end
        else begin
            state <= 4;
        end
    end
    // 1011
    else begin
        detected <= 1;
        if (din == 0) begin
            state <= 2;
        end
        else begin
            state <= 1;
        end
    end
end

end

endmodule

`default_nettype wire