// as for request buffer fifo's reduced version is used so here full and empty conditons are verified 

`timescale 1ns/1ps
module request_buffer_tb;

    reg clk = 0;
    reg rst = 1;
    reg wr_en = 0;
    reg rd_en = 0;
    reg [15:0] wr_data = 0;
    wire [15:0] rd_data;
    wire full;
    wire empty;
    integer i;
    integer errors = 0;

    request_buffer #(.DEPTH(8), .DATA_W(16)) dut(
        .clk(clk), 
        .rst(rst),
        .wr_en(wr_en), 
        .wr_data(wr_data),
        .rd_en(rd_en), 
        .rd_data(rd_data),
        .full(full), 
        .empty(empty)
    );

    always #5 clk = ~clk;
    initial begin
        $dumpfile("build/waveforms/request_buffer_tb.vcd");
        $dumpvars(0, request_buffer_tb);
    end
    initial begin
        $monitor("time=%0t wr=%b rd=%b in=%h out=%h full=%b empty=%b",
                 $time, wr_en, rd_en, wr_data,rd_data, full, empty);
    end
    initial begin

        // Reset
        #20;
        rst = 0;

        // Test 1: FIFO order
        wr_en = 1;
        for (i = 1; i <= 4; i = i + 1) begin
            wr_data = 16'hA000 + i;
            #10;
        end
        wr_en = 0;
        rd_en = 1;
        for (i = 1; i <= 4; i = i + 1) begin
            if (rd_data !== (16'hA000 + i)) begin
                errors = errors + 1;
                $display("FIFO order FAIL");
            end
            #10;
        end
        rd_en = 0;
        if (empty !== 1'b1)
            errors = errors + 1;
        // Test 2: Full condition
        wr_en = 1;
        for (i = 0; i < 8; i = i + 1) begin
            wr_data = 16'hB000 + i;
            #10;
        end
        if (full !== 1'b1)
            errors = errors + 1;
        // Write when full
        wr_data = 16'hDEAD;
        #10;
        wr_en = 0;
        // Read all data
        rd_en = 1;
        for (i = 0; i < 8; i = i + 1) begin
            if (rd_data !== (16'hB000 + i)) begin
                errors = errors + 1;
                $display("FIFO data FAIL");
            end
            #10;
        end
        rd_en = 0;
        if (empty !== 1'b1)
            errors = errors + 1;
        // Test 3: Simultaneous write and read
        wr_en = 1;
        wr_data = 16'hC001;
        #10;
        if (rd_data !== 16'hC001)
            errors = errors + 1;
        rd_en = 1;
        wr_data = 16'hC002;
        #10;
        wr_en = 0;
        rd_en = 0;
        if (rd_data !== 16'hC002 || empty !== 1'b0)
            errors = errors + 1;
        #20;
        if (errors == 0)
            $display("ALL TESTS PASS");
        else
            $display("Total failures = %0d", errors);
        $finish;

    end

endmodule