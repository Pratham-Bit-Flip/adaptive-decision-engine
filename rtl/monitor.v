// Monitor :- Counts accepted CPU and DMA requests during a fixed window, then saves the counts as a snapshot and pulses window at the end
//( so that nothing will left in the end ).
module monitor #(
    parameter WIDTH = 4,
    parameter WINDOW_LEN = 15
)(
    input clk,
    input rst,
    input cpu_req,
    input dma_req,
    output reg  window ,
    output reg [WIDTH - 1:0] cpu_snap,
    output reg [WIDTH - 1:0] dma_snap
);

reg [WIDTH-1:0] cpu_count;
reg [WIDTH-1:0] dma_count;
reg [3:0] timer;

always @(posedge clk or posedge rst) begin
    if(rst)begin
        window <= 0;
        cpu_snap <= 0;
        cpu_count <= 0;
        dma_count <= 0;
        dma_snap <= 0 ;
        timer <= 0 ;
    end else begin
        if(timer == WINDOW_LEN - 1)begin
            // snap need to include finnal req also 
            cpu_snap <= cpu_count + cpu_req;
            dma_snap <= dma_count + dma_req;
            cpu_count <= 0;
            dma_count <= 0;
            timer <= 0;
            window <= 1;
        end else begin
            if(cpu_req)
                cpu_count <= cpu_count + 1;
            if(dma_req)
                dma_count <= dma_count + 1;
            timer <= timer + 1;
            window <= 0;
        end

    end   

end


endmodule