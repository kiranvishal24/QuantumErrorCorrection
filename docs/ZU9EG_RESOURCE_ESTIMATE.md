# Phase 0 — ZCU102 (XCZU9EG) Resource Capacity Estimate

**Date:** 2026-12-15 12:02:33 +0530
**Source:** AMD/Xilinx Zynq UltraScale+ MPSoC Overview Data Sheet (**DS891**) and ZCU102 Evaluation Board User Guide (**UG1182**).

## 1. XCZU9EG Programmable Logic (PL) Resources

| Resource | Available on XCZU9EG | Notes |
|---|---|---|
| System Logic Cells | ~599,550 (~600K) | — |
| CLB LUTs | **274,080** | SLICEL + SLICEM (SLICEM supports distributed RAM up to 8.8 Mb) |
| CLB Flip-Flops | **548,160** | — |
| Block RAM (BRAM36) | **912** blocks (**32.1 Mb** total) | 36 Kb each (usable as dual 18 Kb blocks) |
| DSP48E2 Slices | **2,520** | 27x18 multiplier + 48-bit accumulator |
| PS Subsystem | Quad Cortex-A53 + Dual Cortex-R5F | Runs Ubuntu Linux on APU; connected to PL via AXI |

## 2. Pre-Design Decoder Resource Estimate (Planning Estimate)

*Note: Exact BRAM and logic budgets will be computed from real Stim DEM node/edge counts in Phase 2.*

- **Detectors per round (rotated surface code):** `~ d² - 1`
  - `d = 3`: ~8 detectors/round
  - `d = 5`: ~24 detectors/round
  - `d = 7`: ~48 detectors/round
  - `d = 11`: ~120 detectors/round
- **Window size (`2d` rounds illustrative):**
  - `d = 5` (10 rounds): ~240 nodes
  - `d = 11` (22 rounds): ~2,640 nodes, on the order of 10k+ circuit-level edges
- **Estimated BRAM footprint:** At ~64–128 bits per node/edge entry across node table, edge table, syndrome ring buffer, and peeling stack, a `d = 11` window requires roughly **1.5–3 Mb** of BRAM (~45–90 BRAM36 blocks out of 912 available, i.e., **< 10% of BRAM**).
- **Estimated LUT/FF/DSP footprint:** A sequential sweep-based Union-Find core + AXI DMA + AXI-Lite + round injector + window controller + counters is logic- and BRAM-dominated and expected to use a modest fraction of the 274,080 LUTs and very few DSP48E2 slices.
- **Conclusion:** The ZU9EG has ample BRAM and logic headroom for `d = 3, 5, 7` and likely `d = 11+`, with exact limits to be measured in Phases 2–8.
