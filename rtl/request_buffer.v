// Request buffer is nothing but a synchronous FIFO design(not a full fifo some part of it);
//that stores {timestamp, address} and shows its oldest entry on rd_data until it is popped.
module request_buffer #(
    parameter DEPTH = 8,
    parameter DATA_W = 16
)(
    input clk,
    input rst,
    input wr_en,
    input [DATA_W-1:0] wr_data,
    input rd_en,
    output wire [DATA_W-1:0] rd_data,
    output wire full,
    output wire empty
);
localparam ADDR_W = $clog2(DEPTH);
reg [DATA_W-1:0] mem [0:DEPTH-1];
reg [ADDR_W:0] wptr;
reg [ADDR_W:0] rptr;
assign empty = (wptr == rptr);  // empty condition
assign full = (wptr[ADDR_W] != rptr[ADDR_W]) && (wptr[ADDR_W-1:0] == rptr[ADDR_W-1:0]); // full condition using MSB bit 
// Combinational read
assign rd_data = mem[rptr[ADDR_W-1:0]];
always @(posedge clk or posedge rst) begin
    if(rst) begin
        wptr <= 0;
        rptr <= 0;
    end else begin
        if(wr_en && !full) begin
            mem[wptr[ADDR_W-1:0]] <= wr_data;
            wptr <= wptr + 1;
        end
        if(rd_en && !empty) begin
            rptr <= rptr + 1;
        end
    end
end
endmodule