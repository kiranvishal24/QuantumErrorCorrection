# Handoff

**Last updated:** 2026-12-18 14:16:54 +0530

## Current Phase
- **Phase 6 Complete** -> Starting **Phase 7 (Correlated second pass)** on branch `phase-7-correlated-pass`.

## What Is Finished
- **Phases 0, 2, 3, 4, 5, 6:** Complete (`phase-0-complete` .. `phase-6-complete`). Phase 1 skipped per `CR-003`.
- **Phase 6 Results (`tb_window_stream.v` in `xsim`):** `wins=6 max_q=3 misses=4 failures=0` (`439,425 ns`).

## What Is In Progress
- Starting Phase 7 (`phase-7-correlated-pass`):
  - Add correlated partner edge ID (`edge_partner[0:MAX_EDGES-1]`, loaded from `tbl_wdata[45:32]` via `REG_GRAPH_LOAD_DATA1`) and two-pass reweighting FSM (`ST_PASS2_REWEIGHT`) to `rtl/uf_core.v` when `cfg_mode == QEC_MODE_CORRELATED` (`2`).
  - Add `tb/tb_uf_correlated.v` (pure Verilog `xsim` testbench) testing pass-1 vs. pass-2 reweighting and runtime mode switching (`0 -> 1 -> 2`).

## Exact Next Steps
1. Update `rtl/uf_core.v` with `edge_partner` and `ST_PASS2_REWEIGHT` for `cfg_mode == 2`.
2. Write `tb/tb_uf_correlated.v` and `vivado/PHASE7_GUI_INSTRUCTIONS.md`, then verify in Vivado `xsim`.
