# UART from Verilog to GDSII on SKY130

![HDL:Verilog](https://img.shields.io/badge/HDL-Verilog-125C83) ![Protocol:8N1](https://img.shields.io/badge/Protocol-8N1-08776B) ![Flow:OpenLane 2](https://img.shields.io/badge/Flow-OpenLane%202-63499E) ![PDK:SKY130](https://img.shields.io/badge/PDK-SKY130-9C542A)

![UART ASIC project](images/uart_rtl_to_gdsii_banner.png)

This 8N1 UART includes a revised receiver and self-checking simulations. The [original RTL snapshot](https://github.com/shivam-du/uart-rtl-to-gdsii/tree/2eed58d8ef1fe1dc90caebe4c4a716839c5c663f) predates the receiver changes. The OpenLane 2 report, SKY130 layout images and implementation metrics describe the earlier design. The revised RTL has not been through physical signoff. The design connects a baud generator, transmitter and receiver under a [single top module](rtl/uart_top.v). The default clock is 50 MHz and the target line rate is 9,600 baud.

[Technical report](report/UART_RTL_to_GDSII_Report.pdf.pdf) · [LaTeX source](https://github.com/shivam-du/UART_RTL_to_GDSII_Report) · [Flow configuration](config.json) · [Layout gallery](images/)

![Final UART layout in KLayout](images/Final_GDSII_Layout_in_KLayout.png)

[Architecture](#architecture) · [Run the loopback test](#run-the-loopback-test) · [Test an independent serial source](#test-an-independent-serial-source) · [Timing and integration](#timing-and-integration) · [Physical implementation](#physical-implementation) · [Floorplan and clock tree](#floorplan-and-clock-tree) · [Routing and physical checks](#routing-and-physical-checks) · [Next steps](#next-steps)

## Architecture

```mermaid
flowchart LR
  A[tx_data and tx_start] --> TX[Transmitter]
  C[System clock] --> B[Baud divider]
  B -->|baud_tick| TX
  TX --> D[Serial TX]
  E[Serial RX] --> F[Two flip-flops]
  F --> G[Start detection and local timer]
  G --> H[Data sampling and stop check]
  H --> I[rx_data and rx_done]
  C --> G
```

The current transmitter and receiver share a system clock. Each uses its own timing reference for bit boundaries. The transmitter shifts on the divider tick. The receiver starts its timer when it detects a synchronized low level. This allows incoming frames to begin between local transmit ticks.

| Interface | Direction | Meaning |
| --- | --- | --- |
| clk, rst | Input | System clock and synchronous active-high reset |
| tx_data, tx_start | Input | Parallel word and start request, accepted when idle |
| tx, tx_busy | Output | Serial stream and transmitter status |
| rx | Input | Asynchronous serial line, idle high |
| rx_data, rx_done | Output | Last accepted word and one-clock valid pulse |

### Reading an 8N1 frame

![Start, eight payload bits and one stop bit](images/uart_frame_flowchart.png)

For **0x53**, the transmitted payload is 1, 1, 0, 0, 1, 0, 1, 0 in time order. A low start bit precedes the payload and a high stop bit follows it. At the nominal rate, each bit lasts about 104.17 µs. Ten bits per frame permit at most 960 payload bytes per second without gaps.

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

### What a passing run establishes

| Simulation | Stimulus | Checked outcome |
| --- | --- | --- |
| Integrated loopback | Every byte from 0x00 through 0xFF | Received byte matches and rx_done deasserts after one cycle |
| Independent serial input | 256 bytes at alternating bit periods | Correct data and one accepted event per frame |
| Short low pulse | 30 ns at a nominal 160 ns bit period | No received byte |
| Invalid framing | Low stop bit | No received byte |

The two self-checking simulations passed in Icarus Verilog. The asynchronous test varies the period across the sequence, so each byte is tested at one of the three periods. It does not establish a maximum baud mismatch tolerance. The divider and transmitter also have separate [baud](tb/tb_baud_generator.v) and [TX](tb/tb_uart_tx.v) benches for waveform inspection.

## Timing and integration

The [transmitter](rtl/uart_tx.v) uses the [baud generator](rtl/baud_generator.v) to send a start bit, eight data bits least-significant bit first and a stop bit. At 50 MHz and 9,600 baud the integer divider is 5,208.

The [receiver](rtl/uart_rx.v) synchronizes RX through two flip-flops, confirms the start bit near its midpoint and samples once per bit thereafter. It discards frames with a low stop bit. The external top-level ports are unchanged. Direct uart_rx instantiations must replace the baud_tick input with the CLKS_PER_BIT parameter (at least four clocks per bit).

With a 50 MHz clock, the integer divider produces about 9,600.61 baud. On RX, a short pulse that has returned high by the start confirmation point is rejected. Once a start is confirmed, the receiver collects data bits in increasing bit-index order. A valid stop updates the output. A bad stop leaves the last accepted word unchanged.

### Original RTL and waveform archive

The following schematics and traces belong to the earlier shared-tick implementation. Use the source files and simulation commands above for the revised RX timing.

![Original ASIC architecture with a shared baud tick](images/complete_uart_internal_architecture.png)

<details>
<summary>Baud generator architecture, RTL and simulation</summary>

![baud rate generator architecture](images/baud_rate_generator_architecture.png)

![baud generator rtl](images/baud_generator_rtl.png)

![baud generator waveform](images/baud_generator_waveform.png)

</details>

<details>
<summary>Transmitter architecture, RTL and simulation</summary>

![uart transmitter architecture](images/uart_transmitter_architecture.png)

![uart tx rtl](images/uart_tx_rtl.png)

![transmitter waveform](images/transmitter_waveform.png)

</details>

<details>
<summary>Earlier receiver architecture, RTL and simulation</summary>

![uart receiver architecture](images/uart_receiver_architecture.png)

![uart rx rtl](images/uart_rx_rtl.png)

![receiver wavefrom](images/receiver_wavefrom.png)

</details>

<details>
<summary>Original top-level hierarchy and loopback waveform</summary>

![uart design architecture](images/uart_design_architecture.png)

![uart top](images/uart_top.png)

![uart top rtl](images/uart_top_rtl.png)

![uart waveform](images/uart_waveform.png)

</details>

## Physical implementation

With OpenLane 2 and the SKY130 PDK configured, run `openlane config.json` from the repository root. The configuration targets a 20 ns period on **clk**. The flow uses Yosys for synthesis and OpenROAD for floorplanning, placement, clock tree synthesis and routing.

Running the command on main builds the revised sources. To inspect the design associated with the report, use the original snapshot linked above. Tool versions and PDK revisions can affect the resulting placement and timing.

![Stages from behavioral RTL to a routed layout](images/asic_design_flow_full.png)

<details>
<summary>OpenLane automation and synthesis stages</summary>

![openlane2 internal workflow](images/openlane2_internal_workflow.png)

![synthesis flow](images/synthesis_flow.png)

![physical design flow](images/physical_design_flow.png)

</details>

| Stage | Reported result |
| --- | --- |
| Synthesis | 219 standard cells, including 55 sequential cells, occupying 2,539.936 µm² |
| Floorplan | 7,658.18 µm² die, 5,009.80 µm² core, 64.09% utilization |
| Routing | 314 nets, 8,404 µm wire length, 1,804 vias, zero overflow |
| Physical checks | Zero Magic DRC violations, Netgen LVS match and zero antenna violations |

[Placement](images/Standard_Cell_Placement.png) · [Clock tree](images/clock_tree_synthesis.png) · [Detailed routing](images/Detailed_Routing_of_Standard_Cell_Interconnections.png) · [Metal and vias](images/Close-Up_View_of_Metal_Layers_and_Via_Structures.png)

These figures summarize [Chapter 7](https://github.com/shivam-du/UART_RTL_to_GDSII_Report/blob/main/chapters/chapter7_results.tex). The repository includes screenshots and the report. Generated run directories, raw signoff logs and the GDSII binary are outside the tracked files. Record tool and PDK versions when comparing a new run.

## Floorplan and clock tree

The original floorplan reserved 5,009.80 µm² of core area inside the die. The report lists a floorplan standard-cell area of 3,210.58 µm². This is a later stage than the 2,539.936 µm² synthesis figure. Use the area from the same stage when comparing utilization.

![Placement of standard cells within the original core](images/Standard_Cell_Placement.png)

Placement optimization reduced estimated half-perimeter wire length from 3,351.5 µm to 3,207.2 µm, about 4.3%. This estimate measures net bounding boxes. The final routed wire length includes actual metal paths.

<details>
<summary>Standard-cell rows, pin locations and power grid</summary>

![Standard Cell Rows Generated During Floorplanning](images/Standard_Cell_Rows_Generated_During_Floorplanning.png)

![Input pins placement](images/Input_pins_placement.png)

![Output pin placement](images/Output_pin_placement.png)

![top pins placement](images/top_pins_placement.png)

![Bottom pin Placement](images/Bottom_pin_Placement.png)

![Power Distribution Network (PDN) Generation](images/Power_Distribution_Network_%28PDN%29_Generation.png)

</details>

![Clock tree synthesis stage](images/clock_tree_synthesis.png)

The report lists six clock nets, five clock buffers, three clock inverters and 78 timing repair buffers. A 20 ns target describes the constraint. Checking the timing margin independently requires the setup and hold reports for each corner.

## Routing and physical checks

![Original detailed routing result](images/Final_Detailed%20Routed_Layout_of_the_UART_ASIC.png)

The reported routing utilization is 14.71%. Inspect the gallery to see where signal traces change layers and how pins connect to the cell rows.

<details>
<summary>Routing stages, pin escapes and internal connections</summary>

![routing flow](images/routing_flow.png)

![top pins routing](images/top_pins_routing.png)

![bottom pin routing](images/bottom_pin_routing.png)

![Left-Side Input Pin Routing and Internal Signal Connections](images/Left-Side_Input_Pin_Routing_and_Internal_Signal_Connections.png)

![Zoomed View of Input Pin Routing](images/Zoomed_View_of_Input_Pin_Routing.png)

![Zoomed View of Output Pin Routing](images/Zoomed_View_of_Output_Pin_Routing.png)

![Detailed Routing of Standard Cell Interconnections](images/Detailed_Routing_of_Standard_Cell_Interconnections.png)

![Detailed Internal Routing with Filler Cells and Hold Buffers](images/Detailed_Internal_Routing_with_Filler_Cells_and_Hold_Buffers.png)

</details>

![Physical verification workflow](images/physical_verification.png)

Magic checks layout geometry against the selected design rules. Netgen compares the extracted connectivity with the reference netlist. The [physical verification chapter](https://github.com/shivam-du/UART_RTL_to_GDSII_Report/blob/main/chapters/chapter6_physical_verification.tex) also lists worst reported drops of 0.1605 mV on VPWR and 0.2330 mV on VGND. These results depend on the original design and analysis assumptions.

| Zoomed layout | Metal and via detail |
| --- | --- |
| ![Zoomed GDSII layout](images/Zoomed_GDSII_layout.png) | ![Close-Up View of Metal Layers and Via Structures](images/Close-Up_View_of_Metal_Layers_and_Via_Structures.png) |

## Next steps

Rebuild the receiver revision and archive the timing, DRC, LVS and antenna reports with the exact RTL revision. For protocol testing, extend the independent source to sweep phase and rate for each byte, then exercise resets inside a frame and long bursts with no idle gap.

[Shivam Chaurasiya](https://github.com/shivam-du) · [MIT license](LICENSE)
