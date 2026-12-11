module ade_top(
    input clk,
    input rst,
    input cpu_wr_en,
    input [7:0] cpu_wr_addr,
    input dma_wr_en,
    input [7:0] dma_wr_addr,
    input mem_ready,
    input [1:0] force_mode,
    output cpu_full,
    output dma_full,
    output grant_cpu,
    output grant_dma,
    output policy_sel
);

wire cpu_empty, dma_empty;
wire [23:0] cpu_data, dma_data;
wire [3:0] cpu_snap, dma_snap;
wire window;
wire mode_select;

reg [15:0] timestamp;

// Timestamp counter
always @(posedge clk or posedge rst) begin
    if(rst)
        timestamp <= 0;
    else
        timestamp <= timestamp + 1;
end

// Policy selection
assign policy_sel = (force_mode == 1) ? 1'b1 : (force_mode == 2) ? mode_select : 1'b0;

request_buffer #(.DATA_W(24)) CPU(
    .clk(clk),
    .rst(rst),
    .wr_en(cpu_wr_en),
    .wr_data({timestamp, cpu_wr_addr}),
    .rd_en(grant_cpu),
    .rd_data(cpu_data),
    .full(cpu_full),
    .empty(cpu_empty)
);

request_buffer #(.DATA_W(24)) DMA(
    .clk(clk),
    .rst(rst),
    .wr_en(dma_wr_en),
    .wr_data({timestamp, dma_wr_addr}),
    .rd_en(grant_dma),
    .rd_data(dma_data),
    .full(dma_full),
    .empty(dma_empty)
);

monitor MON(
    .clk(clk),
    .rst(rst),
    .cpu_req(cpu_wr_en && !cpu_full),
    .dma_req(dma_wr_en && !dma_full),
    .window(window),
    .cpu_snap(cpu_snap),
    .dma_snap(dma_snap)
);

decision_engine DE(
    .clk(clk),
    .rst(rst),
    .window(window),
    .cpu_count(cpu_snap),
    .dma_count(dma_snap),
    .mode_select(mode_select)
);

arbiter ARB(
    .policy_sel(policy_sel),
    .cpu_empty(cpu_empty),
    .dma_empty(dma_empty),
    .cpu_ts(cpu_data[23:8]),
    .dma_ts(dma_data[23:8]),
    .mem_ready(mem_ready),
    .grant_cpu(grant_cpu),
    .grant_dma(grant_dma)
);

endmodule