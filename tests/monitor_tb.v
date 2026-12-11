// after request ends priorty will change if it crss 60 to 80 percent window 

`timescale 1ns/1ps
module monitor_tb;

    reg clk = 0;
    reg rst = 1;
    reg cpu_req = 0;
    reg dma_req = 0;

    wire window;
    wire [3:0] cpu_snap;
    wire [3:0] dma_snap;

    monitor #(.WIDTH(4), .WINDOW_LEN(8)) dut(
        .clk(clk),
        .rst(rst),
        .cpu_req(cpu_req),
        .dma_req(dma_req),
        .window(window),
        .cpu_snap(cpu_snap),
        .dma_snap(dma_snap)
    );

    always #5 clk = ~clk;

    // Waveform dump
    initial begin
        $dumpfile("build/waveforms/monitor_tb.vcd");
        $dumpvars(0, monitor_tb);
    end

    // Monitor
    initial begin
        $monitor("time=%0t cpu_req=%b dma_req=%b window=%b cpu_snap=%d dma_snap=%d",
                 $time, cpu_req, dma_req, window, cpu_snap, dma_snap);
    end

    initial begin

        #20;
        rst = 0;

        // Test 1: 6 CPU requests and 2 DMA requests
        cpu_req = 1; dma_req = 0; #10;
        cpu_req = 1; dma_req = 0; #10;
        cpu_req = 1; dma_req = 1; #10;
        cpu_req = 1; dma_req = 0; #10;
        cpu_req = 1; dma_req = 0; #10;
        cpu_req = 0; dma_req = 1; #10;
        cpu_req = 0; dma_req = 0; #10;
        cpu_req = 1; dma_req = 0; #10;
        if (window === 1'b1 &&
            cpu_snap === 4'd6 &&
            dma_snap === 4'd2)
            $display("Test 1 PASS");
        else
            $display("Test 1 FAIL");

        // Test 2: 2 CPU requests and 4 DMA requests
        cpu_req = 1; dma_req = 1; #10;
        cpu_req = 1; dma_req = 1; #10;
        cpu_req = 0; dma_req = 1; #10;
        cpu_req = 0; dma_req = 1; #10;
        cpu_req = 0; dma_req = 0; #10;
        cpu_req = 0; dma_req = 0; #10;
        cpu_req = 0; dma_req = 0; #10;
        cpu_req = 0; dma_req = 0; #10;
        if (window === 1'b1 &&
            cpu_snap === 4'd2 &&
            dma_snap === 4'd4)
            $display("Test 2 PASS");
        else
            $display("Test 2 FAIL");

        // Final phase (no request floating )
        cpu_req = 0;    
        dma_req = 0;
        #50;
        $display("Simulation completed");
        $finish;

    end

endmodule