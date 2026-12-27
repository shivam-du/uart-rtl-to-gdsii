`timescale 1ns/1ps
module tb_uart_top;
    reg clk = 0, rst = 1, tx_start = 0;
    reg [7:0] tx_data = 0;
    wire tx, tx_busy, rx_done;
    wire [7:0] rx_data;
    integer i;
    uart_top #(.CLK_FREQ(100), .BAUD_RATE(10)) dut(
        .clk(clk), .rst(rst), .tx_start(tx_start), .tx_data(tx_data),
        .tx(tx), .rx(tx), .tx_busy(tx_busy), .rx_done(rx_done), .rx_data(rx_data));
    always #5 clk = ~clk;
    initial #500000 $fatal(1, "Timeout at byte %0d", i);
    initial begin
        if ($test$plusargs("waves")) begin
            $dumpfile("waveforms/uart_top.vcd");
            $dumpvars(0,tb_uart_top);
        end
        repeat (4) @(negedge clk);
        rst = 0;
        for (i = 0; i < 256; i = i + 1) begin
            while (tx_busy) @(negedge clk);
            tx_data = i[7:0];
            tx_start = 1;
            @(negedge clk);
            tx_start = 0;
            while (rx_done !== 1'b1) @(negedge clk);
            if (rx_data !== i[7:0]) $fatal(1,"Sent %h, received %h", tx_data,rx_data);
            @(negedge clk);
            if (rx_done !== 1'b0) $fatal(1,"rx_done pulse too long");
        end
        $display("PASS: 256 loopback bytes");
        $finish;
    end
endmodule
