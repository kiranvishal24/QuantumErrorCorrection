# Handoff

**Last updated:** 2026-12-15 14:32:24 +0530

## Current Phase
- **Phase 3 Complete** -> Starting **Phase 4 (Weighted growth and runtime graph loading)** on branch `phase-4-weighted-graph`.

## What Is Finished
- **Phase 0:** Literature check, Stim+PyMatching curve (`d=3,5,7`), ZU9EG estimate (`phase-0-complete`).
- **Phase 1:** Skipped per `CR-003`.
- **Phase 2:** Architecture, memory budget, test plan, paper trace, shared headers (`phase-2-complete`).
- **Phase 3:** Pure Verilog `uf_core.v` + `tb_uf_core_plain.v` passed `2,009 / 2,009` tests in Vivado `xsim`; `synth_1` passed with 0 errors (`51,523` LUTs / `18.80%`, `47,724` FFs / `8.71%`). Merged to `main` and tagged `phase-3-complete`.

## What Is In Progress
- Setting up Phase 4 (`phase-4-weighted-graph`): weighted growth verification on Stim circuit-level DEMs, runtime graph reload (`d=3` -> `d=5` without resynthesis), and baseline clock constraint `.xdc`.

## Exact Next Steps
1. Generate circuit-level Stim DEM + syndrome test vectors for `d=3` and `d=5` (`scripts/gen_phase4_vectors.py`).
2. Add `tb/tb_uf_core_weighted.v` (pure Verilog) testing weighted mode (`cfg_mode = 1`) and runtime graph reload (`d=3` -> `d=5`) in Vivado `xsim`.
3. Add `vivado/constraints/zcu102_clk.xdc` (100 MHz baseline clock) and run `xsim` + `synth_1` in Vivado GUI.

## Environment Details
- **Vivado Project:** `/home/magiclab/kiran/qec/QuantumErrorCorrection/vivado/qec_uf_zcu102/qec_uf_zcu102.xpr` (Board: ZCU102 `xczu9eg-ffvb1156-2-e`).
- **Verilog Rule (`DEC-007`):** Pure Verilog (`.v`/`.vh`) only, no SystemVerilog.
- **No-Tcl Rule (`DEC-001`):** Vivado GUI only.
