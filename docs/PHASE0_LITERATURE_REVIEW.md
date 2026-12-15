# Phase 0 — Literature Review & Positioning Check

**Date:** 2026-12-15 12:02:33 +0530

## 1. Key Literature Summary

| Work | Platform / Device | Decoder / Focus | Key Figures / Notes | Relevance to This Project |
|---|---|---|---|---|
| **Delfosse & Nickerson** (*Quantum* 2021) | Software / theory | Union-Find (UF) + peeling | Almost-linear time complexity for topological codes | Algorithmic foundation of our PL decoder core |
| **Helios** (Liyanage et al., *arXiv:2301.08419*, *IEEE TQE* 2024) | Virtex UltraScale+ **VCU129** (XCVU29P) | Distributed hybrid tree-grid Union-Find | Average 11.5 ns/round at `d = 21` under 0.1% phenomenological noise; sublinear scaling via massive parallel resources | State-of-the-art FPGA UF speed benchmark; targets a much larger Virtex device, not a resource-bounded SoC closed loop |
| **Riverlane Local Clustering Decoder (LCD)** (*Nat. Commun.* 2025; Barber et al., *Nat. Electron.* 2025) | FPGA | Local Clustering Decoder | Single-window real-time decoding beating the backlog problem up to `d = 21` | Demonstrates windowed real-time FPGA decoding |
| **Parallel Window / Sandwich Decoding** (Tan et al., *PRX Quantum* 2023; Skoric et al., *Nat. Commun.*) | Theory / software | Windowed & parallel-in-time decoding | Sliding-window (`commit + buffer`) and parallel window schemes | Basis for our sliding-window controller design |
| **LILLIPUT** (Das et al., *ASPLOS* 2022) | FPGA | Lookup-table decoder | Low-latency LUT-based decoding for small code distances | Alternative decoder class for small `d` |
| **backlog** (`jcedrik/backlog`, GitHub) | Software / VHDL | Weighted UF, correlated decoding, sliding/parallel windows | Stim + sinter integration | Closest open software/VHDL reference for weighted UF & correlated pass |
| **ZCU102 / ZU9EG QEC Prototyping** (e.g., *Arqade* predecoding, *TIDE* quantum control) | Zynq UltraScale+ **ZCU102** (XCZU9EG) | Predecoders, neural/cluster partial decoders, deterministic control | Uses PS+PL heterogeneous architecture on ZU9EG for quantum control and predecoding | Confirms ZCU102 is actively used for QEC prototyping, while leaving room for an open, runtime-reconfigurable closed-loop UF + backlog platform |

## 2. Positioning Statement Review (Section 3.2)

> *"Unlike Helios and other FPGA decoders, which target large devices and report decoder-only average latency on fixed lattices, this work focuses on a resource-bounded, runtime-reconfigurable decoder on a single Zynq UltraScale+ SoC that closes the loop on-chip: syndromes are streamed at a controlled rate, decoded in sliding windows and verified against ground truth, while backlog and worst-case latency are measured under load. The design is released as an open, reproducible platform."*

**Review outcome:**
- **No contradiction found.** Literature search confirms that Helios targets a much larger Virtex UltraScale+ VCU129 (XCVU29P), and ZCU102 works in the literature focus on control processors or predecoding stages rather than a complete open, runtime-reconfigurable weighted Union-Find closed-loop benchmark measuring backlog and tail latency under overload.
- We retain the Section 3 positioning rules strictly: **do not claim to be the first**, and **do not claim to be faster than Helios**.
