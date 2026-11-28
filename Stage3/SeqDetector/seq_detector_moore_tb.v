`timescale 1ns/1ps
`default_nettype none

module seq_detector_moore_tb();

reg clk = 0;
reg reset = 0;
reg din = 0;

wire detected;

integer errors = 0;
integer i = 1;

localparam [4:0] REG_WIDTH = 10;
reg [REG_WIDTH - 1:0] test_sequence = 'b0101100000;

task send_next_bit();
    begin
        @(negedge clk);
        din = test_sequence[REG_WIDTH - i];
        i = i + 1;
    end
endtask

// 1. Timing and width: after 1011, detected is high for exactly one clock after final 1 and only for that clock.
task det_timing();
    begin
        test_sequence = 'b0101100000;
        repeat(5) begin
            send_next_bit();
        end
        @(negedge clk);
        if (detected !== 1) begin
            $display("ERROR. Sequence not detected at %0d, din = %0d, sequence_number = %0d", $time, din, test_sequence[REG_WIDTH - (i-1)]);
            errors = errors + 1;
        end
        i = 1;
        din = 0;   
        repeat(5) begin
            @(negedge clk);
            if (detected !== 0) begin
                $display("ERROR. Detected is high for longer than 1 clock at %0d", $time);
                errors = errors + 1;
            end
        end 
    end
endtask

// 4. After mid-run reset zeroes the output.
task mid_reset();
    begin
        test_sequence = 'b0101100000;
        repeat(4) begin
            send_next_bit();
        end
        @(negedge clk);
        din = 0;
        reset = 1;
        send_next_bit();
        reset = 0;
        @(negedge clk);
        if (detected !== 0) begin
            $display("ERROR. Detected != 0 mid-reset at %0d, reset = %0d", $time, reset);
            errors = errors + 1;
        end
        din = 0;
        i = 1;
    end
endtask

// 6. output during and after reset: det is 0 while reset is held and right after release.
task reset_task();
    begin
        reset = 1;
        din = 0;
        //testing reset for 10 cycles.
        repeat (10) begin
            @(negedge clk);
            if (detected !== 0) begin
                $display("ERROR. Detected != 0 during reset at %0d, reset = %0d", $time, reset);
                errors = errors + 1;
            end
        end
        reset = 0;
        @(negedge clk);
        if (detected !== 0) begin
            $display("ERROR. Detected != 0 right after reset at %0d, reset = %0d", $time, reset);
            errors = errors + 1;
        end
    end
endtask

seq_detector_moore dut (.clk(clk), .reset(reset), .din(din), .detected(detected));

always begin 
    #4 clk = 1;
    #4 clk = 0;
end

initial begin
    $dumpfile("seq_detector_moore.vcd");
    $dumpvars(0, seq_detector_moore_tb);
    
    //6
    reset_task();

    //1
    det_timing();

    
    // 2. No false detection. Iteration, what's the right answer
    // 3. No "start over" on a wrong bit.

    // 5. overlap, 1011011 gives two detections
    

    //4
    mid_reset();


if (errors > 0) begin
    $display("FAIL. The moore sequence detector design had %0d errors", errors);
end
else begin 
    $display("PASS. The moore sequence detector design had no errors.");
end

$finish;
end

endmodule



`default_nettype wire