`timescale 1ns/1ps

module ade_perf_tb;

    reg clk = 0;
    reg rst = 1;

    reg cpu_wr_en = 0;
    reg dma_wr_en = 0;

    reg [7:0] cpu_wr_addr = 0;
    reg [7:0] dma_wr_addr = 0;

    reg mem_ready = 0;
    reg [1:0] force_mode = 0;

    wire cpu_full;
    wire dma_full;
    wire grant_cpu;
    wire grant_dma;
    wire policy_sel;

    integer cpu_requests = 0;
    integer dma_requests = 0;

    integer cpu_grants = 0;
    integer dma_grants = 0;

    integer policy_changes = 0;
    integer mode;
    integer i;

    reg previous_policy = 0;

    ade_top dut (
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

    // Count requests and grants
    always @(posedge clk) begin

        if (!rst) begin

            if (cpu_wr_en && !cpu_full)
                cpu_requests = cpu_requests + 1;

            if (dma_wr_en && !dma_full)
                dma_requests = dma_requests + 1;

            if (grant_cpu)
                cpu_grants = cpu_grants + 1;

            if (grant_dma)
                dma_grants = dma_grants + 1;

            if (policy_sel != previous_policy) begin
                policy_changes = policy_changes + 1;

                $display("Policy changed to %b at %0t",
                          policy_sel, $time);
            end

            previous_policy = policy_sel;

        end
        else begin
            previous_policy = policy_sel;
        end
    end

    initial begin

        if (!$value$plusargs("mode=%d", mode))
            mode = 2;

        force_mode = mode;

        $dumpfile("build/waveforms/ade_perf.vcd");
        $dumpvars(0, ade_perf_tb);

        repeat (2) @(negedge clk);
        rst = 0;
        mem_ready = 1;

        // CPU heavy workload
        $display("CPU heavy workload");

        for (i = 0; i < 100; i = i + 1) begin

            @(negedge clk);

            cpu_wr_en = 1;
            dma_wr_en = (i % 10 == 0);

        end

        // DMA heavy workload
        $display("DMA heavy workload");

        for (i = 0; i < 100; i = i + 1) begin

            @(negedge clk);

            cpu_wr_en = (i % 10 == 0);
            dma_wr_en = 1;

        end

        // Mixed workload
        $display("Mixed workload");

        for (i = 0; i < 100; i = i + 1) begin

            @(negedge clk);

            cpu_wr_en = (i % 2 == 0);
            dma_wr_en = (i % 2 == 1);

        end

        // Stop generating requests
        @(negedge clk);

        cpu_wr_en = 0;
        dma_wr_en = 0;

        // Allow pending requests to complete
        repeat (50) @(negedge clk);

        $display("-----------------------------");
        $display("Mode = %0d", mode);
        $display("CPU requests = %0d", cpu_requests);
        $display("DMA requests = %0d", dma_requests);
        $display("CPU grants = %0d", cpu_grants);
        $display("DMA grants = %0d", dma_grants);
        $display("Policy changes = %0d", policy_changes);
        $display("-----------------------------");

        $finish;

    end

endmodule