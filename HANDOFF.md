# Handoff

**Last updated:** 2026-12-15 14:48:53 +0530

## Current Phase
- **Phase 4 Complete** -> Starting **Phase 5 (PS to PL integration and closed loop on the board)** on branch `phase-5-ps-pl-loop`.

## What Is Finished
- **Phase 0, Phase 2, Phase 3, Phase 4:** Complete (`phase-0-complete`, `phase-2-complete`, `phase-3-complete`, `phase-4-complete`). Phase 1 skipped per `CR-003`.
- **Phase 4 Results:**
  - `tb_uf_core_weighted.v` passed `202 / 202` tests in `xsim` (weighted vs plain + `d=3` Stim DEM + runtime AXI4-Lite reload to `d=5` Stim DEM without resynthesis).
  - `uf_top` `synth_1` passed with `0` errors (`52,419` LUTs / `19.13%`, `48,068` FFs / `8.77%`).

## What Is In Progress
- Starting Phase 5 (`phase-5-ps-pl-loop`):
  - PL: AXI4-Stream single-shot wrapper (`rtl/uf_axis_bridge.v` + `rtl/uf_pl_top.v`) connecting AXI DMA MM2S/S2MM to `uf_top`.
  - Vivado GUI guide for Zynq UltraScale+ MPSoC + AXI DMA Block Design, Implementation, and Bitstream generation.
  - PS (Ubuntu on ZCU102 ARM): `/dev/mem` / UIO AXI-Lite + DMA driver + Stim sampler + PyMatching baseline + single-shot closed-loop runner.

## Exact Next Steps
1. Tag `phase-5-start`, branch `phase-5-ps-pl-loop`.
2. Implement `rtl/uf_axis_bridge.v`, `rtl/uf_pl_top.v`, and `tb/tb_uf_pl_top.v` (pure Verilog, `xsim`-verified).
3. Implement PS software (`ps/qec_ps_driver.py` / `ps/qec_dma.c`) and `vivado/PHASE5_GUI_INSTRUCTIONS.md`.
