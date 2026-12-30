# HLS Vector Coprocessor

Vector coprocessor for **Euclidean Distance** and **Dot Product** (1024-element, 10-bit vectors) built with Vitis HLS and SystemVerilog. The design can target any Xilinx FPGA board; the provided constraints, Clocking Wizard IP, and reported results target the **Nexys4 DDR / Nexys A7-100T**.

## Prerequisites

- **Vitis HLS** (IP packaging)
- **Vivado** (synthesis, implementation, bitstream generation), the specific version used was the 2025.2 one
- **MATLAB** (UART verification driver)
- A Xilinx FPGA board with USB-UART (results below measured on Nexys4 DDR)

## Build

1. **Package the HLS IP (Vitis HLS):**
   - Create an HLS project with `hls/coprocessor.cpp` and `hls/coprocessor.hpp` (top function: `coprocessor_main`, target clock period: `7.33 ns`).
   - Run **C Synthesis** and **Export RTL** as a Vivado IP. *(Optional: run C/RTL verification with `hls/tb/tb_operations.cpp`.)*
2. **Assemble the Vivado project:**
   - Create an RTL project and add all files in `rtl/` (set `rtl/top.sv` as top).
   - Add the constraints (`nexysa7/constraints.xdc`) and the Clocking Wizard IP (located in `nexysa7/ip/clk_wiz_0/clk_wiz_0.xci`, configured for 136 MHz).
   - Add the exported HLS IP path under **Settings -> IP -> Repository** or open the IP Catalog, right-click the new tab and click Add Repository, there paste the location of your unzipped export, then add `coprocessor_main` from the IP Catalog with default instance name `coprocessor_main_0`.
3. **Implement and program:**
   - Run Synthesis, Implementation, and Generate Bitstream, then program the board via Hardware Managr.
   - **Estimated build time from Synthesis to Bitstream:** (falta esto, especificando cuanto se demoro y las specs del pc).
4. **Verify over UART (MATLAB):**
   - Set the board's COM port in `driver/coprocessorTesting.m` (115200 baud) and run the script.

## Overview

### Pragma Usage

```cpp
#pragma HLS ARRAY_PARTITION variable=x cyclic factor=128 dim=1
#pragma HLS ARRAY_PARTITION variable=y cyclic factor=128 dim=1
#pragma HLS BIND_STORAGE variable=x type=ram_2p impl=auto
#pragma HLS BIND_STORAGE variable=y type=ram_2p impl=auto

SIMPLE_LOOP: for (int i = 0; i < N; ++i) {
    #pragma HLS PIPELINE II=1
    #pragma HLS UNROLL factor=256
    ...
}
```

- **`ARRAY_PARTITION cyclic factor=128` + `UNROLL factor=256`**: Exploration across `(128,128)`, `(256,128)`, and `(256,256)` showed that `(unroll=256, partition=128)` matches the lowest latency of `(256,256)` with fewer resources. With dual-port banks (`ram_2p`), 128 banks provide `128 x 2 = 256` reads/cycle.
- **`BIND_STORAGE type=ram_2p impl=auto`**: Forcing `impl=auto` lets the tool decide
the memory implementation for us.
- **`PIPELINE II=1` and scaling limit**: Processes 256 elements per cycle. Scaling to `unroll=512` reduced 100 MHz latency to 22 cycles but failed timing/resource constraints and was discarded.

### Operating Frequency

- Vitis HLS estimated a maximum frequency of **137.37 MHz** (`7.28 ns`) from the initial `10 ns` synthesis, which failed timing when applied directly.
- Relaxing the constraint closed timing at **136.45 MHz** (`7.33 ns`) in Vitis HLS, and at **133 MHz** (`7.52 ns`) in Vivado implementation.

### Latency and Throughput

Latency and Initiation Interval (`II`) were obtained from the **Vitis HLS C Synthesis** reports; core throughput is computed as `f_clk / II`:

| Clock Frequency | Latency (cycles) | Latency (ns) | Interval / II (cycles) |
| :--- | :---: | :---: | :---: |
| **100 MHz (10 ns)** | 24 | 240.00 | 25 |
| **136 MHz (7.35 ns)** | 27 | 197.91 | 28 |

- Raising the clock to **136 MHz** adds 3 pipeline cycles (`24 -> 27`) but lowers execution time from **240.00 ns** to **197.91 ns** (~17.5% faster).
- **Core throughput**: **4.00 Mops/s** at 100 MHz, and **4.86 Mops/s** at 136 MHz.

### Resource Usage

Measured for `coprocessor_main` (`partition=128`, `unroll=256`, `136 MHz`, targeting Nexys4 DDR) from Vitis HLS C Synthesis and post-implementation Vivado (with configurations -hierarchical -hierarchical_percentages on):

| Stage | DSP | FF | LUT |
| :--- | :---: | :---: | :---: |
| **Vitis HLS C Synthesis** (136 MHz) | 128 (53.33%) | 18,148 (14.31%) | 29,876 (47.12%) |
| **Vivado Implementation** (133 MHz, core) | 240 (100.00%) | 13,414 (10.58%) | 13,497 (21.29%) |

During C Synthesis, HLS maps half of the multiplications to LUTs and half to DSP48E1 MACs (`128` DSPs); Vivado implementation maps additional multiplications to all **240** DSPs, cutting LUT usage by more than half.

### Synthesis and Implementation time

Synthesis and implementation ran in a personal computer equipped with an AMD Ryzen 5 5500, NVIDIA GeForce RTX 3060 and 16 GB of RAM.
Synthesis time: 44 seconds
Implementation time: 7 minutes and 9 seconds