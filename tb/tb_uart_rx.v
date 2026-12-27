`timescale 1ns/1ps
module tb_uart_rx;
    reg clk = 0, rst = 1, rx = 1;
    wire [7:0] rx_data;
    wire rx_done;
    integer count = 0, i;
    reg [7:0] expected;
    uart_rx #(.CLKS_PER_BIT(16)) dut(.clk(clk),.rst(rst),.rx(rx),
        .rx_data(rx_data),.rx_done(rx_done));
    always #5 clk = ~clk;
    always @(negedge clk) if (rx_done) begin
        if (rx_data !== expected) $fatal(1,"Expected %h, got %h",expected,rx_data);
        count = count + 1;
    end
    task frame;
        input [7:0] data;
        input integer period;
        input stop_bit;
        integer k;
        begin
            expected = data;
            rx = 0;
            #(period);
            for (k=0;k<8;k=k+1) begin
                rx = data[k];
                #(period);
            end
            rx = stop_bit;
            #(period);
            rx = 1;
        end
    endtask
    initial begin
        #40 rst = 0;
        #33 rx = 0;
        #30 rx = 1;
        #1800;
        if (count != 0) $fatal(1,"False start accepted");
        frame(8'h53,160,0);
        #2000;
        if (count != 0) $fatal(1,"Bad stop accepted");
        for (i=0;i<256;i=i+1) begin
            #3;
            frame(i[7:0],156 + 4*(i%3),1);
            if (count != i+1) $fatal(1,"Missing or extra byte at %d",i);
        end
        $display("PASS: false start, invalid stop and 256 asynchronous bytes");
        $finish;
    end
    initial #500000 $fatal(1,"Receiver timeout");
endmodule
