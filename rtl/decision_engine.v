//Decision_Engine: - Reads the snapshot at each window pulse, switches the policy to Priority
module decision_engine(
    input clk,
    input rst,
    input window,
    input [3:0]cpu_count,
    input [3:0] dma_count,
    output wire [4:0] total_count,
    output reg [3:0] dwell_count,
    output wire mode_select,
    output wire above_80,
    output wire below_60,
    output wire hold
);
//copararision logic
assign total_count = cpu_count + dma_count;
assign above_80 = (cpu_count * 5 > total_count * 4);
assign below_60 = (cpu_count * 5 < total_count * 3);
assign hold = (total_count == 0) || !(above_80 || below_60);
// Dwell Counter + FSM
reg mode;
localparam FIFO = 1'b0;
localparam PRIORITY = 1'b1;
assign mode_select =(mode ==PRIORITY);
always @(posedge clk or posedge rst) begin
    if (rst) begin
    dwell_count <= 4'b0000;
    mode <= FIFO;
    end
    else if(window) begin
    case(mode)
        FIFO: begin
            if(above_80)begin
                if(dwell_count == 1)begin
                mode <= PRIORITY;
                dwell_count <= 4'b0000;
                end else begin
                dwell_count <= dwell_count + 1;
                end
            end else begin
            dwell_count <= 4'b0000;
            end
        end
        PRIORITY : begin
            if(below_60)begin
                 if(dwell_count == 1)begin
                mode <= FIFO;
                dwell_count <= 4'b0000;
                end else begin
                dwell_count <= dwell_count + 1;
                end
            end else begin
            dwell_count <= 4'b0000;
            end
        end
    endcase
    end
end
    
endmodule  
