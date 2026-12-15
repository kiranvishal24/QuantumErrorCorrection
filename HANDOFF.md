# Handoff

**Last updated:** 2026-12-15 12:11:51 +0530

## Current Phase
- **Phase 3 (Union-Find core v1 — plain, small distance)** — In progress on branch `phase-3-uf-core-v1`.

## What Is Finished
- **Pre-Phase 0 & Phase 0:** Repo created and pushed to `https://github.com/kiranvishal24/QuantumErrorCorrection`; Phase 0 complete (`phase-0-complete`).
- **Phase 1:** Skipped per `CR-003`.
- **Phase 2:** Architecture, memory budget (`52 / 912` BRAM36), test plan, paper trace, and shared headers complete (`phase-2-complete`).
- **Phase 3 (`phase-3-uf-core-v1`):**
  - Implemented sequential sweep-based Union-Find + peeling core in pure Verilog (`rtl/uf_core.v`).
  - Implemented self-checking pure-Verilog `xsim` testbench `tb/tb_uf_core_plain.v` (directed + 1,000 random `d = 3` and 1,000 random `d = 5` tests = 2,009 total tests).
  - Wrote Vivado 2024.2 GUI instructions in `vivado/PHASE3_GUI_INSTRUCTIONS.md`.

## What Is In Progress
- Waiting for user to run `tb_uf_core_plain.v` in Vivado 2024.2 `xsim` and run Synthesis on `uf_core.v` per `vivado/PHASE3_GUI_INSTRUCTIONS.md`, and share the results.

## Exact Next Steps
1. User executes `vivado/PHASE3_GUI_INSTRUCTIONS.md` (create project, run `xsim`, run synthesis, share pass/fail + utilization/timing reports).
2. Log Phase 3 exit-gate evidence, merge `phase-3-uf-core-v1` to `main`, tag `phase-3-complete`, and begin Phase 4 (Weighted growth & runtime graph loading).

## Open Questions Waiting on User
- Awaiting `xsim` simulation summary and Synthesis utilization/timing reports from Vivado 2024.2 GUI.

## Environment Details
- **Host OS:** Linux Ubuntu (same machine runs software tools and Vivado 2024.2).
- **Board:** Xilinx ZCU102 (Zynq UltraScale+ ZU9EG); Vivado board files installed.
- **FPGA Tools:** Vivado 2024.2 (GUI only — **no Tcl scripts or batch flows**).
- **Simulator:** Vivado `xsim`.
- **GitHub:** `https://github.com/kiranvishal24/QuantumErrorCorrection`.
