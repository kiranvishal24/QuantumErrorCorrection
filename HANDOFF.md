# Handoff

**Last updated:** 2026-12-15 12:09:58 +0530

## Current Phase
- **Phase 2 Complete** -> Ready to start **Phase 3 (Union-Find core v1 — plain, small distance)** on branch `phase-3-uf-core-v1`.

## What Is Finished
- **Pre-Phase 0 & Phase 0:** Repo created and pushed to `https://github.com/kiranvishal24/QuantumErrorCorrection`; Phase 0 literature check, Stim+PyMatching curve (`d = 3, 5, 7`), and ZU9EG resource estimate complete (`phase-0-complete`).
- **Phase 1:** Skipped per `CR-003`.
- **Phase 2 (`phase-2-architecture`):**
  - Ran `scripts/phase2_dem_sizing.py` on real Stim `rotated_memory_z` DEMs (`d = 3, 5, 7, 11`, `rounds = 2d`).
  - Froze module boundaries, handshakes, register map, packet formats, table formats, and sequential sweep-based UF FSM in `docs/PHASE2_ARCHITECTURE_SPEC.md`.
  - Created synchronized shared headers `rtl/qec_uf_defs.vh` and `ps/qec_uf_defs.h`.
  - Verified BRAM36 budget (`52 / 912` = 5.7% at `d = 11` capacity) in `docs/PHASE2_MEMORY_BUDGET.md`.
  - Documented `xsim` test plan in `docs/PHASE2_TEST_PLAN.md` and step-by-step paper trace in `docs/PHASE2_PAPER_TRACE.md`.

## What Is In Progress
- None.

## Exact Next Steps
1. Tag `phase-3-start` on `main` and create branch `phase-3-uf-core-v1`.
2. Implement the pure SystemVerilog Union-Find core v1 (`rtl/uf_core.sv`) and self-checking `xsim` testbench (`tb/tb_uf_core_plain.sv`) for `d = 3` and `d = 5` code-capacity syndromes.
3. Provide step-by-step Vivado 2024.2 GUI instructions for you to run `xsim` and synthesis, then verify and log the reports.

## Open Questions Waiting on User
- None.

## Environment Details
- **Host OS:** Linux Ubuntu (same machine runs software tools and Vivado 2024.2).
- **Board:** Xilinx ZCU102 (Zynq UltraScale+ ZU9EG); Vivado board files installed.
- **FPGA Tools:** Vivado 2024.2 (GUI only — **no Tcl scripts or batch flows**), Vitis 2024.2 installed.
- **Simulator:** Vivado `xsim`.
- **GitHub:** `https://github.com/kiranvishal24/QuantumErrorCorrection` (authenticated via `gh`).
