`timescale 1ns/1ps
// UART receiver by Shivam Chaurasiya. CLKS_PER_BIT >= 4, DATA_WIDTH >= 1.
// Qualify the start at half a bit, then sample at one-bit intervals.
module uart_rx #(
    parameter integer DATA_WIDTH = 8,
    parameter integer CLKS_PER_BIT = 5208
)(
    input wire clk, rst, rx,
    output reg [DATA_WIDTH-1:0] rx_data,
    output reg rx_done
);
    localparam IDLE = 2'd0, START = 2'd1, DATA = 2'd2, STOP = 2'd3;
    localparam integer CW = $clog2(CLKS_PER_BIT);
    localparam integer BW = (DATA_WIDTH > 1) ? $clog2(DATA_WIDTH) : 1;
    (* ASYNC_REG = "TRUE" *) reg rx_meta, rx_sync;
    reg [1:0] state;
    reg [CW-1:0] timer;
    reg [BW-1:0] index;
    reg [DATA_WIDTH-1:0] buffer;

    always @(posedge clk) begin
        if (rst) begin
            rx_meta <= 1;
            rx_sync <= 1;
        end else begin
            rx_meta <= rx;
            rx_sync <= rx_meta;
        end
    end

    always @(posedge clk) begin
        if (rst) begin
            state <= IDLE;
            timer <= 0;
            index <= 0;
            buffer <= 0;
            rx_data <= 0;
            rx_done <= 0;
        end else begin
            rx_done <= 0;
            if (state == IDLE) begin
                if (!rx_sync) begin
                    timer <= CLKS_PER_BIT / 2 - 1;
                    state <= START;
                end
            end else if (timer != 0) begin
                timer <= timer - 1'b1;
            end else begin
                timer <= CLKS_PER_BIT - 1;
                case (state)
                    START: begin
                        index <= 0;
                        state <= rx_sync ? IDLE : DATA;
                    end
                    DATA: begin
                        buffer[index] <= rx_sync;
                        if (index == DATA_WIDTH - 1)
                            state <= STOP;
                        else
                            index <= index + 1'b1;
                    end
                    STOP: begin
                        if (rx_sync) begin
                            rx_data <= buffer;
                            rx_done <= 1;
                        end
                        state <= IDLE;
                    end
                    default: state <= IDLE;
                endcase
            end
        end
    end
endmodule
