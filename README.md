# FPGA 256x256 Systolic Array

A high-performance 256×256 systolic array implementation for FPGA-based matrix multiplication, designed for HBM-equipped FPGAs like the Xilinx Alveo U280.

## Overview

This project implements a **256×256 systolic array** with 65,536 Processing Elements (PEs), capable of performing high-throughput matrix multiplication for machine learning inference and scientific computing applications.

### Key Specifications

| Specification | Value |
|---------------|-------|
| Array Size | 256 × 256 |
| Total PEs | 65,536 |
| Data Width | 16-bit (INT16) |
| Accumulator Width | 32-bit |
| Peak Throughput | **13.1 TOPS** @ 100MHz |
| Peak Throughput | **26.2 TOPS** @ 200MHz |

### Comparison with Google TPU

| Metric | This Design | TPU v1 | TPU v3 |
|--------|-------------|--------|--------|
| Array Size | 256×256 | 256×256 | 2× 128×128 |
| Total MACs | 65,536 | 65,536 | 32,768 |
| Data Type | INT16 | INT8 | BF16 |

## Project Structure

```
FPGA-SystolicArray-256x256/
├── systolic-array-hardware/
│   ├── PE.sv                    # Processing Element
│   ├── SystolicArrayTile.sv     # 256x256 array using generate
│   ├── Controller.sv            # Data flow controller
│   ├── FSM.sv                   # Finite state machine
│   ├── RegisterFile.sv          # Input data registers
│   ├── ShiftRegister.sv         # Shift register for systolic feeding
│   ├── SystolicArrayTop.sv      # Top-level integration
│   ├── PE_tb.sv                 # PE testbench
│   ├── SystolicArray_tb.sv      # Parameterized array testbench
│   └── SystolicArray256_tb.sv   # 256x256 specific testbench
├── systolic-array-software/
│   ├── SystolicArray.h          # Hardware definitions
│   ├── main.c                   # Driver and test application
│   └── Makefile                 # Build system
├── img/                         # Documentation images
└── README.md
```

## Hardware Architecture

### Processing Element (PE)

Each PE performs the fundamental multiply-accumulate operation:
```
ACC <= ACC + (A_in × B_in)
```

Data flows systolically:
- **A (activations)**: Left → Right
- **B (weights)**: Top → Down
- **C (results)**: Accumulated in each PE

### Systolic Data Flow

```
        B[0]    B[1]    B[2]    ...    B[255]
          ↓       ↓       ↓              ↓
A[0] → [PE] → [PE] → [PE] → ... → [PE] →
          ↓       ↓       ↓              ↓
A[1] → [PE] → [PE] → [PE] → ... → [PE] →
          ↓       ↓       ↓              ↓
  ⋮        ⋮       ⋮       ⋮              ⋮
          ↓       ↓       ↓              ↓
A[255]→ [PE] → [PE] → [PE] → ... → [PE] →
```

## Simulation

### Prerequisites

- Icarus Verilog (`iverilog`) for RTL simulation
- GCC for software simulation

### Running Hardware Simulation

```bash
cd systolic-array-hardware

# Test the Processing Element
iverilog -g2012 -o pe_sim.out PE_tb.sv PE.sv && vvp pe_sim.out

# Test parameterized array (8x8 for speed)
iverilog -g2012 -o array_sim.out SystolicArray_tb.sv SystolicArrayTile.sv PE.sv && vvp array_sim.out

# Test 256x256 array (slow but thorough)
iverilog -g2012 -o array256_sim.out SystolicArray256_tb.sv SystolicArrayTile.sv PE.sv && vvp array256_sim.out
```

### Running Software Simulation

```bash
cd systolic-array-software

# Build and run
make run
```

## Target Platforms

### Recommended: Xilinx Alveo U280

| Resource | Available | Usage Estimate |
|----------|-----------|----------------|
| DSP Slices | 9,024 | ~65,536 (requires optimization) |
| LUTs | 1,205,303 | ~500,000 |
| BRAM | 4.5 MB | ~2 MB |
| HBM | 8 GB @ 460 GB/s | Matrix storage |

**Note:** A full 256×256 array with INT16 precision exceeds the DSP count of most FPGAs. Implementation options:
1. Use LUT-based multipliers (larger area)
2. Time-multiplex DSPs (lower throughput)
3. Reduce array size to 96×96 (fits in Alveo U280 DSPs)

### Alternative: Smaller Arrays

The design is parameterized. Modify `ARRAY_SIZE` for different targets:

| Array Size | PEs | DSPs Needed | Suitable FPGA |
|------------|-----|-------------|---------------|
| 8×8 | 64 | 64 | PYNQ-Z2 (Zynq-7020) |
| 32×32 | 1,024 | 1,024 | Alveo U50 |
| 64×64 | 4,096 | 4,096 | Alveo U200 |
| 96×96 | 9,216 | 9,216 | Alveo U280 |
| 256×256 | 65,536 | 65,536 | Custom ASIC / Multi-FPGA |

## Performance

### Theoretical Peak

At 100 MHz with 65,536 PEs:
- **Operations/cycle**: 65,536 MACs = 131,072 ops
- **Peak throughput**: 13.1 TOPS (INT16)
- **Matrix multiply time**: ~768 cycles for 256×256 × 256×256

### Memory Bandwidth Requirements

For sustained operation at 100 MHz:
- Input bandwidth: 256 × 16-bit × 100 MHz = 409.6 GB/s
- Output bandwidth: 256 × 32-bit × 100 MHz = 819.2 GB/s
- **Requires HBM** for full utilization

## LLM Inference Capacity

With this 256×256 array on an Alveo U280:

| Model Size | Quantization | Feasibility |
|------------|--------------|-------------|
| 1-3B params | INT8 | Good performance |
| 7B params | INT4 | Moderate speed |
| 13B params | INT4 | Slow but possible |

## References

- [Google TPU Architecture](https://cloud.google.com/tpu/docs/system-architecture-tpu-vm)
- [Systolic Arrays for Matrix Multiplication](https://en.wikipedia.org/wiki/Systolic_array)
- [Xilinx Alveo U280 Data Sheet](https://www.xilinx.com/products/boards-and-kits/alveo/u280.html)

## License

MIT License - See LICENSE file for details.
