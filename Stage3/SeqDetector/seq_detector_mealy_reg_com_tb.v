`timescale 1ns/1ps
`default_nettype none

/*Testbench checks the requirements:
1) Timing and width: det = 1 only when the final 1 of 1011 is on din and 0 in all slots before and after.
2) No false detections. Iterating through all 10-bit values to spot edge cases.
3) No start over on wrong bit (same check as for 2)
4) Mid-run reset: get to 101, reset, then there should be no detection on 1.
5) Overlap: 1011011 gives a second detection (hand-written test, also covered by 2)
6) Reset: det = 0 while reset = 1 and right after release, esp when setting din = 1 and reset = 1 together after reaching 101.
*/

//Known gaps: Reset only verified during state 101. Async vs sync reset not tested.

module seq_detector_mealy_tb();

reg clk = 0;
reg reset = 0;
reg din = 0;

wire detected;

integer errors = 0;
integer i = 0;
integer k = 0;

localparam[4:0] REG_WIDTH = 10;
reg [REG_WIDTH - 1:0] test_sequence = 'b0000011010;
reg expected_detected = 'b0;

task quick_reset();
    begin
        din = 0;
        reset = 1;
        i = 0;
        @(negedge clk);
        reset = 0;
        @(negedge clk);
    end
endtask

//Sends next bit in the sequence to the DUT. If i >= REG_WIDTH, send 0.
task send_next_bit();
    begin
        @(negedge clk);
        if (i >= REG_WIDTH) begin
            din = 0;
        end
        else begin
            din = test_sequence[i];
        end
        i = i + 1;
    end
endtask

// 1.
task det_timing();
    begin
        @(negedge clk);
        test_sequence = 'b0000011010;
        repeat(4) begin
            send_next_bit();
            #1;
            if(detected !== 0) begin
                $display("ERROR. False detection at %0d, din = %0d, bit position = %0d", $time, din, i-1);
                errors = errors + 1;
            end
        end
        send_next_bit();
        #1;
        if(detected !== 1) begin
            $display("ERROR. Sequence not detected at %0d, din =%0d, bit position = %0d", $time, din, i-1);
            errors = errors + 1;
        end
        repeat(5) begin
            send_next_bit();
            #1;
            if (detected !== 0) begin
                $display ("ERROR. Detected is high for longer than 1 clock at %0d", $time);
                errors = errors + 1;
            end
        end
    end
endtask

// 2., 3.
task iteration_test();
    begin
        for (k = 0; k < (1 << REG_WIDTH); k = k + 1 ) begin
            test_sequence = k;
            repeat(REG_WIDTH) begin
                send_next_bit();

                //clk low
                #1;
                expected_detected = (i >= 4 && test_sequence[i-1 -:4] === 4'b1101);
                if (detected !== expected_detected) begin
                    if (errors < 20) begin
                        $display("ERROR. Abnormal detection at %0d, sequence (sent right to left) %b, i = %0d, shift_register = %b", $time, test_sequence, i, dut.shift_register);
                    end
                    errors = errors + 1;
                end

                //clk high
                #4;
                expected_detected = (i >= 3 && test_sequence[i-1 -:3] === 3'b101);
                if (detected !== expected_detected) begin
                    if (errors < 20) begin
                        $display("ERROR. Abnormal detection at %0d, sequence (sent right to left) %b, i = %0d", $time, test_sequence, i);
                    end
                    errors = errors + 1;
                end
            end
            i = 0;
            din = 0;
            reset = 1;
            @(negedge clk);
            @(negedge clk);
            reset = 0;
        end
    end
endtask

// 4.
task mid_run_reset();
    begin
        test_sequence = 'b0000111010;
        repeat(4) begin
            send_next_bit();
        end
        @(negedge clk);
        reset = 1;
        din = 0;
        @(negedge clk);
        reset = 0;
        din = 1;
        #1;
        if (detected !== 0) begin
            $display("ERROR. Detected != 0. State was likely not reset at %0d.", $time);
            errors = errors + 1;
        end
        @(negedge clk);
        din = 1;
        #1;
        if (detected !== 0) begin
            $display("ERROR. Detected != 0 after mid run reset at %0d, reset = %0d", $time, reset);
            errors = errors + 1;
        end
    end
endtask

// 5.
task overlap_test();
    begin
        test_sequence = 'b0011011010;
        repeat(5) begin
            send_next_bit();
        end
        #1;
        if (detected !== 1) begin
            $display("ERROR. First detection failed at %0d, test sequence = %b", $time, test_sequence);
            errors = errors + 1;
        end
        repeat(3) begin
            send_next_bit();
        end
        #1;
        if (detected !== 1) begin
            $display("ERROR. Overlapping sequence not detected at %0d, test sequence = %b", $time, test_sequence);
            errors = errors + 1;
        end
    end
endtask

// 6.
task reset_test();
    begin
        reset = 1;
        din = 0;
        //testing reset for 10 cycles
        repeat(10) begin
            @(negedge clk);
            if (detected !== 0) begin
                $display("ERROR. Detected != 0 during reset at %0d, reset = %0b", $time, reset);
                errors = errors + 1;
            end
        end
        reset = 0;
        @(negedge clk);
        if (detected !== 0) begin
            $display("ERROR. Detected != 0 right after reset at %0d, reset =%0b", $time, reset);
            errors = errors + 1;
        end
        test_sequence = 'b0000011010;
        repeat(5) begin
            send_next_bit();
        end
        reset = 1;
        din = 1;
        #1;
        if (detected !== 0) begin
            $display("ERROR. Detected != 0 on state 101 during reset at %0d, reset = %0d", $time, reset);
            errors = errors + 1;
        end
        i = 0;
        @(negedge clk);
        reset = 0;
        din = 0;
        @(negedge clk);
    end
endtask

seq_detector_mealy_reg_com dut(.clk(clk), .reset(reset), .din(din), .detected(detected));

always begin
    #4 clk = 1;
    #4 clk = 0;
end

initial begin
    $dumpfile("seq_detector_mealy.vcd");
    $dumpvars(0, seq_detector_mealy_tb);

    // 6.
    reset_test();

    quick_reset();

    // 1.
    det_timing();

    quick_reset();

    // 2. 3.
    iteration_test();

    quick_reset();
    // 4.
    mid_run_reset();
    
    quick_reset();

    // 5.
    overlap_test();

    quick_reset();

    if (errors > 0) begin
        $display("FAIL. The mealy sequence detector design had %0d errors", errors);
    end
    else begin
        $display("PASS. The mealy sequence detector design had no errors.");
    end

    $finish;
end

endmodule

`default_nettype wire
