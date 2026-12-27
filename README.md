# UART from Verilog to GDSII on SKY130

This 8N1 UART includes a revised receiver and self-checking simulations. The [original RTL snapshot](https://github.com/shivam-du/uart-rtl-to-gdsii/tree/2eed58d8ef1fe1dc90caebe4c4a716839c5c663f) predates the receiver changes. The OpenLane 2 report, SKY130 layout images and implementation metrics describe the earlier design. The revised RTL has not been through physical signoff. The design connects a baud generator, transmitter and receiver under a [single top module](rtl/uart_top.v). The default clock is 50 MHz and the target line rate is 9,600 baud.

[Technical report](report/UART_RTL_to_GDSII_Report.pdf.pdf) · [LaTeX source](https://github.com/shivam-du/UART_RTL_to_GDSII_Report) · [Flow configuration](config.json) · [Layout gallery](images/)

![Final UART layout in KLayout](images/Final_GDSII_Layout_in_KLayout.png)

## Run the loopback test

Install Icarus Verilog and optionally GTKWave. From the repository root, run

```sh
mkdir -p waveforms
iverilog -g2012 -s tb_uart_top -o uart.vvp rtl/*.v tb/tb_uart_top.v
vvp uart.vvp +waves
gtkwave waveforms/uart_top.vcd
```

The [loopback bench](tb/tb_uart_top.v) connects TX to RX at ten clocks per bit. It checks all 256 byte values and the one-cycle receive pulse. Omit +waves to skip waveform generation.

## Test an independent serial source

```sh
iverilog -g2012 -s tb_uart_rx -o rx.vvp rtl/uart_rx.v tb/tb_uart_rx.v
vvp rx.vvp
```

The [receiver bench](tb/tb_uart_rx.v) rejects a short false start and an invalid stop bit, then checks 256 bytes with varying phase and bit periods of 156, 160 and 164 ns against a nominal 160 ns. Both benches use fatal errors and timeouts.

## Timing and integration

The [transmitter](rtl/uart_tx.v) uses the [baud generator](rtl/baud_generator.v) to send a start bit, eight data bits least-significant bit first and a stop bit. At 50 MHz and 9,600 baud the integer divider is 5,208.

The [receiver](rtl/uart_rx.v) synchronizes RX through two flip-flops, confirms the start bit near its midpoint and samples once per bit thereafter. It discards frames with a low stop bit. The external top-level ports are unchanged. Direct uart_rx instantiations must replace the baud_tick input with the CLKS_PER_BIT parameter (at least four clocks per bit).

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
