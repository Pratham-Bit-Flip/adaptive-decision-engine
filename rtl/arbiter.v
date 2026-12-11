//rbiter : - Picks which requester goes to memory this cycle
module arbiter #(
    parameter TS_W = 16
)(
    input policy_sel,
    input cpu_empty,
    input dma_empty,
    input [TS_W-1:0] cpu_ts,
    input [TS_W-1:0] dma_ts,
    input mem_ready,
    output reg grant_cpu,
    output reg grant_dma
);
wire [TS_W-1:0] diff;
wire cpu_older_or_equal;
assign diff = cpu_ts - dma_ts;
assign cpu_older_or_equal = (diff == 0) || diff[TS_W-1];   
always @(*) begin
    grant_cpu = 0;
    grant_dma = 0;
    if(mem_ready) begin
        if(!cpu_empty && dma_empty)
            grant_cpu = 1;  // cpu
        else if(cpu_empty && !dma_empty)
            grant_dma = 1;  // dma 
        else if(!cpu_empty && !dma_empty) begin
            if(policy_sel)
                grant_cpu = 1;            // If both are not then give direct to cpu .
            else if(cpu_older_or_equal)
                grant_cpu = 1;   
            else
                grant_dma = 1;
        end
    end
end

endmodule