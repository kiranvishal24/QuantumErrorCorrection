# Handoff

**Last updated:** 2026-12-15 14:34:38 +0530

## Current Phase
- **Phase 4 (Weighted growth and runtime graph loading)** — In progress on branch `phase-4-weighted-graph`.

## What Is Finished
- **Phase 0, Phase 2, Phase 3:** Complete (`phase-0-complete`, `phase-2-complete`, `phase-3-complete`). Phase 1 skipped per `CR-003`.
- **Phase 4 (`phase-4-weighted-graph`):**
  - Generated real Stim circuit-level DEM tables and syndrome vectors (`d=3, r=6` and `d=5, r=10`, 100 shots each) via `scripts/dem_to_tables.py` into `tb/vectors/`.
  - Documented multi-detector decomposition and 6-bit weight quantisation rules in `docs/PHASE4_DEM_DECOMPOSITION.md`.
  - Implemented pure Verilog AXI4-Lite slave (`rtl/uf_axi_ctrl.v`) and top-level (`rtl/uf_top.v`).
  - Added baseline 100 MHz clock constraint `vivado/constraints/zcu102_clk.xdc`.
  - Implemented self-checking pure Verilog `xsim` testbench `tb/tb_uf_core_weighted.v` (202 tests: directed weighted vs plain + `d=3` DEM + runtime reload to `d=5` DEM without resynthesis/reset).
  - Wrote GUI instructions in `vivado/PHASE4_GUI_INSTRUCTIONS.md`.

## What Is In Progress
- Waiting for user to run `tb_uf_core_weighted.v` in Vivado 2024.2 `xsim` and run Synthesis on `uf_top.v` per `vivado/PHASE4_GUI_INSTRUCTIONS.md`.

## Exact Next Steps
1. User runs Phase 4 `xsim` + `synth_1` in Vivado 2024.2 GUI and shares results.
2. Verify Phase 4 exit gate, merge `phase-4-weighted-graph` to `main`, tag `phase-4-complete`, and start Phase 5 (PS–PL integration & closed loop on ZCU102).
