`timescale 1ns/1ps

module ade_top_tb;
    reg clk = 0;
    reg rst = 1;
    reg cpu_wr_en = 0;
    reg dma_wr_en = 0;
    reg [7:0] cpu_wr_addr = 0;
    reg [7:0] dma_wr_addr = 0;
    reg mem_ready = 0;
    reg [1:0] force_mode = 0;
    wire cpu_full, dma_full;
    wire grant_cpu, grant_dma;
    wire policy_sel;
    integer errors = 0;

    ade_top dut(
        .clk(clk),
        .rst(rst),
        .cpu_wr_en(cpu_wr_en),
        .cpu_wr_addr(cpu_wr_addr),
        .dma_wr_en(dma_wr_en),
        .dma_wr_addr(dma_wr_addr),
        .mem_ready(mem_ready),
        .force_mode(force_mode),
        .cpu_full(cpu_full),
        .dma_full(dma_full),
        .grant_cpu(grant_cpu),
        .grant_dma(grant_dma),
        .policy_sel(policy_sel)
    );

    always #5 clk = ~clk;
    initial begin
        $dumpfile("build/waveforms/ade_top_tb.vcd");
        $dumpvars(0, ade_top_tb);
    end
    initial begin
        $monitor("time=%0t mode=%d policy=%b cpu_wr=%b dma_wr=%b ready=%b cpu_full=%b dma_full=%b grant_cpu=%b grant_dma=%b",
                 $time, force_mode, policy_sel, cpu_wr_en, dma_wr_en,
                 mem_ready, cpu_full, dma_full, grant_cpu, grant_dma);
    end
    // Check the grants on every rising clock edge.
    always @(posedge clk) begin
        if (!rst) begin
            if (grant_cpu && grant_dma) begin
                errors = errors + 1;
                $display("FAIL: Both grants active");
            end
            if (!mem_ready && (grant_cpu || grant_dma)) begin
                errors = errors + 1;
                $display("FAIL: Grant while memory is busy");
            end
        end
    end
    initial begin
        #20;
        rst = 0;
        // Keep memory busy while DMA and CPU enter their FIFOs.
        force_mode = 0;
        mem_ready = 0;
        // DMA arrives first.
        dma_wr_en = 1;
        dma_wr_addr = 8'hA1;
        #10;
        dma_wr_en = 0;
        // CPU arrives one cycle later.
        cpu_wr_en = 1;
        cpu_wr_addr = 8'h01;
        #10;
        cpu_wr_en = 0;
        // Test 1: FIFO selects DMA because its request is older.
        mem_ready = 1;
        #1;
        if (grant_dma === 1'b1 && grant_cpu === 1'b0)
            $display("Test 1 PASS: FIFO selects DMA");
        else begin
            errors = errors + 1;
            $display("Test 1 FAIL: Expected DMA grant");
        end

        // Test 2: Change the policy before the next rising edge.
        // The same two requests are still waiting.
        force_mode = 1;
        #1;

        if (grant_cpu === 1'b1 && grant_dma === 1'b0)
            $display("Test 2 PASS: Priority selects CPU");
        else begin
            errors = errors + 1;
            $display("Test 2 FAIL: Expected CPU grant");
        end

        // Reset the FIFOs and decision engine before adaptive testing.
        rst = 1;
        #20;
        rst = 0;
        force_mode = 2;

        // Test 3: CPU-only traffic for 100 clock cycles.
        cpu_wr_en = 1;
        dma_wr_en = 0;
        #1000;

        if (policy_sel === 1'b1)
            $display("Test 3 PASS: Engine selected Priority");
        else begin
            errors = errors + 1;
            $display("Test 3 FAIL: Expected Priority");
        end

        // Test 4: Switch to DMA-only traffic. force_mode stays at 2.
        cpu_wr_en = 0;
        dma_wr_en = 1;
        #1000;

        if (policy_sel === 1'b0)
            $display("Test 4 PASS: Engine returned to FIFO");
        else begin
            errors = errors + 1;
            $display("Test 4 FAIL: Expected FIFO");
        end

        dma_wr_en = 0;

        if (errors == 0)
            $display("ALL TESTS PASS");
        else
            $display("Total errors = %0d", errors);

        $finish;
    end

endmodule