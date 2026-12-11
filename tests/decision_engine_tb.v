// in this tb per test 1 new window is added so that test can be seen in more windows wether it is succeeding or not after every new window 


`timescale 1ns/1ps
module decision_engine_tb;

    reg clk = 0;
    reg rst = 1;
    reg window = 0;
    reg [3:0] cpu_count = 0;
    reg [3:0] dma_count = 0;
    wire [4:0] total_count;
    wire [3:0] dwell_count;
    wire mode_select;
    wire above_80;
    wire below_60;
    wire hold;

    decision_engine dut(.clk(clk), 
                        .rst(rst), 
                        .window(window),
                        .cpu_count(cpu_count), 
                        .dma_count(dma_count),
                        .total_count(total_count), 
                        .dwell_count(dwell_count),
                        .mode_select(mode_select), 
                        .above_80(above_80),
                        .below_60(below_60), 
                        .hold(hold));

    always #5 clk = ~clk;

    initial begin
        $dumpfile("build/waveforms/decision_engine_tb.vcd");
        $dumpvars(0, decision_engine_tb);
    end

    // Monitor
    initial begin
        $monitor("time=%0t cpu=%d dma=%d window=%b dwell=%d mode=%b",
                  $time, cpu_count, dma_count, window,dwell_count, mode_select);
    end

    initial begin

        #20;
        rst = 0;

        // Test 1: FIFO to Priority
        cpu_count = 9; dma_count = 1;
        window = 1; #10;
        window = 0; #10;
        cpu_count = 9; dma_count = 1;
        window = 1; #10;
        window = 0; #10;
        if (mode_select === 1'b1)
            $display("Test 1 PASS");
        else
            $display("Test 1 FAIL");

        rst = 1; #20;
        rst = 0;

        // Test 2: Remain in FIFO
        cpu_count = 9; dma_count = 1;
        window = 1; #10;
        window = 0; #10;
        cpu_count = 7; dma_count = 3;
        window = 1; #10;
        window = 0; #10;
        cpu_count = 9; dma_count = 1;
        window = 1; #10;
        window = 0; #10;
        if (mode_select === 1'b0)
            $display("Test 2 PASS");
        else
            $display("Test 2 FAIL");

        rst = 1; #20;
        rst = 0;

        // Test 3: Priority to FIFO
        cpu_count = 9; dma_count = 1;
        window = 1; #10;
        window = 0; #10;
        cpu_count = 9; dma_count = 1;
        window = 1; #10;
        window = 0; #10;
        cpu_count = 5; dma_count = 5;
        window = 1; #10;
        window = 0; #10;
        cpu_count = 5; dma_count = 5;
        window = 1; #10;
        window = 0; #10;
        if (mode_select === 1'b0)
            $display("Test 3 PASS");
        else
            $display("Test 3 FAIL");

        rst = 1; #20;
        rst = 0;

        // Test 4: Remain in Priority
        cpu_count = 9; dma_count = 1;
        window = 1; #10;
        window = 0; #10;
        cpu_count = 9; dma_count = 1;
        window = 1; #10;
        window = 0; #10;
        cpu_count = 5; dma_count = 5;
        window = 1; #10;
        window = 0; #10;
        cpu_count = 7; dma_count = 3;
        window = 1; #10;
        window = 0; #10;
        cpu_count = 5; dma_count = 5;
        window = 1; #10;
        window = 0; #10;
        if (mode_select === 1'b1)
            $display("Test 4 PASS");
        else
            $display("Test 4 FAIL");

        #50;
        $display("Simulation completed");
        $finish;

    end

endmodule