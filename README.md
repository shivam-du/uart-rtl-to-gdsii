# UART from Verilog to GDSII on SKY130

An 8N1 serial interface implemented with OpenLane 2 and the SKY130 HD standard-cell library. The design connects a baud generator, transmitter and receiver under a [single top module](rtl/uart_top.v). The default clock is 50 MHz and the target line rate is 9,600 baud.

[Technical report](report/UART_RTL_to_GDSII_Report.pdf.pdf) · [LaTeX source](https://github.com/shivam-du/UART_RTL_to_GDSII_Report) · [Flow configuration](config.json) · [Layout gallery](images/)

![Final UART layout in KLayout](images/Final_GDSII_Layout_in_KLayout.png)

## Run the loopback test

Install Icarus Verilog and optionally GTKWave. From the repository root, run

```sh
mkdir -p waveforms
iverilog -g2012 -s tb_uart_top -o uart.vvp rtl/*.v tb/tb_uart_top.v
vvp uart.vvp
gtkwave waveforms/uart_top.vcd
```

The [testbench](tb/tb_uart_top.v) connects TX to RX and uses a shortened divider of ten clocks per bit. Look for **TEST-1 PASS** for 0x53 and **TEST-2 PASS** for 0xA5. Inspect the [reference waveform](images/uart_waveform.png) alongside the console output. A mismatch prints FAIL, and a missing receive pulse can leave the bench waiting indefinitely.

## How a byte travels

1. The [baud generator](rtl/baud_generator.v) uses integer division. The default parameters yield one tick every 5,208 clocks.
2. The [transmitter](rtl/uart_tx.v) accepts a byte while idle, then sends a low start bit, eight data bits least-significant bit first and a high stop bit.
3. The [receiver](rtl/uart_rx.v) shifts in the data and pulses `rx_done` when it samples a high stop bit.

The shared-tick loopback exercises integration. The RX input currently lacks a synchronizer and independent mid-bit sampling. External transmitter phase offsets, clock drift and framing errors need separate tests.

[Architecture](images/complete_uart_internal_architecture.png) · [Baud bench](tb/tb_baud_generator.v) · [TX bench](tb/tb_uart_tx.v) · [RX bench](tb/tb_uart_rx.v)

## Physical implementation

With OpenLane 2 and the SKY130 PDK configured, run `openlane config.json` from the repository root. The configuration targets a 20 ns period on **clk**. The flow uses Yosys for synthesis and OpenROAD for floorplanning, placement, clock tree synthesis and routing.

| Stage | Reported result |
| --- | --- |
| Synthesis | 219 standard cells, including 55 sequential cells, occupying 2,539.936 µm² |
| Floorplan | 7,658.18 µm² die, 5,009.80 µm² core, 64.09% utilization |
| Routing | 314 nets, 8,404 µm wire length, 1,804 vias, zero overflow |
| Physical checks | Zero Magic DRC violations, Netgen LVS match and zero antenna violations |

[Placement](images/Standard_Cell_Placement.png) · [Clock tree](images/clock_tree_synthesis.png) · [Detailed routing](images/Detailed_Routing_of_Standard_Cell_Interconnections.png) · [Metal and vias](images/Close-Up_View_of_Metal_Layers_and_Via_Structures.png)

These figures summarize [Chapter 7](https://github.com/shivam-du/UART_RTL_to_GDSII_Report/blob/main/chapters/chapter7_results.tex). The repository includes screenshots and the report. Generated run directories, raw signoff logs and the GDSII binary are outside the tracked files. Record tool and PDK versions when comparing a new run.

[Shivam Chaurasiya](https://github.com/shivam-du) · [MIT license](LICENSE)
