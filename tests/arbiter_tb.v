`timescale 1ns/1ps
module arbiter_tb;

    reg policy_sel = 0;
    reg cpu_empty = 1;
    reg dma_empty = 1;
    reg [15:0] cpu_ts = 0;
    reg [15:0] dma_ts = 0;
    reg mem_ready = 0;
    wire grant_cpu;
    wire grant_dma;

    arbiter #(.TS_W(16)) dut(
             .policy_sel(policy_sel),
            .cpu_empty(cpu_empty),
            .dma_empty(dma_empty),
            .cpu_ts(cpu_ts),
            .dma_ts(dma_ts),
            .mem_ready(mem_ready),
            .grant_cpu(grant_cpu),
            .grant_dma(grant_dma)
    );


    initial begin
        $dumpfile("build/waveforms/arbiter_tb.vcd");
        $dumpvars(0, arbiter_tb);
    end


    initial begin
        $monitor("time=%0t policy=%b cpu_empty=%b dma_empty=%b cpu_ts=%d dma_ts=%d mem_ready=%b grant_cpu=%b grant_dma=%b",
                 $time, policy_sel, cpu_empty, dma_empty,cpu_ts, dma_ts, mem_ready, grant_cpu, grant_dma);
    end

    initial begin
        // Test 1: Memory not ready
        mem_ready = 0;
        cpu_empty = 0;
        dma_empty = 0;
        #10;
        if (grant_cpu === 1'b0 && grant_dma === 1'b0)
            $display("Test 1 PASS");
        else
            $display("Test 1 FAIL");

        // Test 2: Both buffers empty
        mem_ready = 1;
        cpu_empty = 1;
        dma_empty = 1;
        #10;
        if (grant_cpu === 1'b0 && grant_dma === 1'b0)
            $display("Test 2 PASS");
        else
            $display("Test 2 FAIL");

        // Test 3: Only CPU request available
        cpu_empty = 0;
        dma_empty = 1;
        #10;
        if (grant_cpu === 1'b1 && grant_dma === 1'b0)
            $display("Test 3 PASS");
        else
            $display("Test 3 FAIL");

        // Test 4: Only DMA request available
        cpu_empty = 1;
        dma_empty = 0;
        #10;
        if (grant_cpu === 1'b0 && grant_dma === 1'b1)
            $display("Test 4 PASS");
        else
            $display("Test 4 FAIL");

        // Test 5: FIFO policy, CPU request is older
        policy_sel = 0;
        cpu_empty = 0;
        dma_empty = 0;
        cpu_ts = 10;
        dma_ts = 20;
        #10;
        if (grant_cpu === 1'b1 && grant_dma === 1'b0)
            $display("Test 5 PASS");
        else
            $display("Test 5 FAIL");

        // Test 6: FIFO policy, DMA request is older
        cpu_ts = 30;
        dma_ts = 15;
        #10;
        if (grant_cpu === 1'b0 && grant_dma === 1'b1)
            $display("Test 6 PASS");
        else
            $display("Test 6 FAIL");

        // Test 7: FIFO policy, equal timestamps
        cpu_ts = 20;
        dma_ts = 20;
        #10;
        if (grant_cpu === 1'b1 && grant_dma === 1'b0)
            $display("Test 7 PASS");
        else
            $display("Test 7 FAIL");

        // Test 8: Priority policy
        policy_sel = 1;
        cpu_ts = 50;
        dma_ts = 10;
        #10;

        if (grant_cpu === 1'b1 && grant_dma === 1'b0)
            $display("Test 8 PASS");
        else
            $display("Test 8 FAIL");

        // Test 9: Priority policy, CPU buffer empty
        cpu_empty = 1;
        dma_empty = 0;
        #10;

        if (grant_cpu === 1'b0 && grant_dma === 1'b1)
            $display("Test 9 PASS");
        else
            $display("Test 9 FAIL");

        // Test 10: Timestamp wraparound, CPU older
        policy_sel = 0;
        cpu_empty = 0;
        dma_empty = 0;
        cpu_ts = 16'hFFFE;
        dma_ts = 16'h0002;
        #10;

        if (grant_cpu === 1'b1 && grant_dma === 1'b0)
            $display("Test 10 PASS");
        else
            $display("Test 10 FAIL");

        // Test 11: Timestamp wraparound, DMA older
        cpu_ts = 16'h0002;
        dma_ts = 16'hFFFE;
        #10;

        if (grant_cpu === 1'b0 && grant_dma === 1'b1)
            $display("Test 11 PASS");
        else
            $display("Test 11 FAIL");

        #20;
        $display("\nSimulation completed");
        $finish;

    end

endmodule