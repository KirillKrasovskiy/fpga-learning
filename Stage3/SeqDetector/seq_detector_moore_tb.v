`timescale 1ns/1ps
`default_nettype none

/*
Testbench checks that the design fulfills these requirements:
1. Timing and width: after 1011, detected is high for exactly one clock after final 1 and only for that clock.
2. No false detection. Iterating through all 10-bit values to spot edge cases, with only detection if last 4 bits are 1011.
3. No "start over" on a wrong bit.
4. Reset mid-match works with no detection.
5. Overlapping sequences should give detections when expected e.g. Sequence 1011011 should give a second detection.
6. Output during and after reset: det is 0 while reset is held and right after release.
*/


module seq_detector_moore_tb();

reg clk = 0;
reg reset = 0;
reg din = 0;

wire detected;

integer errors = 0;
integer i = 1;
integer k = 0;

localparam [4:0] REG_WIDTH = 10;
reg [REG_WIDTH - 1:0] test_sequence = 'b0101100000;
reg expected_detected = 'b0;

task quick_reset();
    begin
        din = 0;
        reset = 1;
        @(negedge clk);
        reset = 0;
        @(negedge clk);
    end
endtask

//Sends next bit in the sequence to the DUT.
task send_next_bit();
    begin
        @(negedge clk);
        if (i > REG_WIDTH) begin
            din = 0;
        end
        else begin
            din = test_sequence[REG_WIDTH - i];
        end
        i = i + 1;
    end
endtask

// 1.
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

// 2., 3.
task input_iteration();
    begin
        for (k = 0; k < (1 << REG_WIDTH); k = k + 1) begin
            test_sequence = k;
            repeat(REG_WIDTH + 1) begin
                send_next_bit();
                expected_detected = (i > 5 && test_sequence[REG_WIDTH -i +5 -:4] === 4'b1011);
                if (detected !== expected_detected) begin
                    if (errors < 20) begin
                        $display("ERROR. Abnormal detection at %0d on sequence %b, i = %0d", $time, test_sequence, i);
                    end
                    errors = errors + 1;
                end
            end
            i = 1;
            din = 0;
            reset = 1;
            @(negedge clk);
            reset = 0;
        end
    end
endtask

// 4.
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
            $display("ERROR. Detected != 0 at mid_run reset at %0d, reset = %0d", $time, reset);
            errors = errors + 1;
        end
        din = 0;
        i = 1;
    end
endtask

// 5. 
task overlap_test();
    begin
        test_sequence = 'b0101101100;
        repeat(8) begin
            send_next_bit();
        end
        @(negedge clk);
        if (detected !== 1) begin
            $display("ERROR. Overlapping sequence not detected at %0d, test sequence = %b", $time, test_sequence);
            errors = errors + 1;
        end
        din = 0;
        i = 1;
    end
endtask

// 6. 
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

    quick_reset();

    //2, 3
    input_iteration();
    
    quick_reset();

    //5
    overlap_test();

    quick_reset();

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