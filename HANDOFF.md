# Handoff

**Last updated:** 2026-12-15 14:52:30 +0530

## Current Phase
- **Phase 5 (PS to PL integration and closed loop on the board)** — In progress on branch `phase-5-ps-pl-loop`.

## What Is Finished
- **Phases 0, 2, 3, 4:** Complete (`phase-0-complete` .. `phase-4-complete`). Phase 1 skipped per `CR-003`.
- **Phase 5 (`phase-5-ps-pl-loop`):**
  - Implemented pure Verilog AXI4-Stream MM2S/S2MM bridge (`rtl/uf_axis_bridge.v`) and PL top (`rtl/uf_pl_top.v`).
  - Implemented pure Verilog `xsim` testbench `tb/tb_uf_pl_top.v` (50 `d=3` Stim shots over AXI4-Lite + AXI4-Stream).
  - Implemented PS Ubuntu runner `ps/qec_ps_runner.py` (Stim + DEM table loader + AXI DMA simple mode + PyMatching baseline; dry-run verified).
  - Wrote Zynq Block Design + Bitstream Vivado 2024.2 GUI instructions in `vivado/PHASE5_GUI_INSTRUCTIONS.md`.

## What Is In Progress
- Waiting for user to run `tb_uf_pl_top.v` in `xsim`, build the `qec_bd` Block Design, and generate the ZCU102 bitstream per `vivado/PHASE5_GUI_INSTRUCTIONS.md`.

## Exact Next Steps
1. User runs `vivado/PHASE5_GUI_INSTRUCTIONS.md` (`xsim` + Block Design + Generate Bitstream + Export Hardware to `vivado/bitstreams/`).
2. Run `ps/qec_ps_runner.py` on the ZCU102 Ubuntu board, verify Phase 5 exit gate, commit `.bd`/`.bit`/`.xsa`, merge to `main`, and start Phase 6 (sliding-window streaming & round injector).
