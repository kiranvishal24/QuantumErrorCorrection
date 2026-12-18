# Handoff

**Last updated:** 2026-12-18 12:21:31 +0530

## Current Phase
- **Phase 5 Complete** -> Starting **Phase 6 (Sliding-window streaming, round injector and backlog instrumentation)** on branch `phase-6-sliding-window`.

## What Is Finished
- **Phases 0, 2, 3, 4, 5:** Complete (`phase-0-complete` .. `phase-5-complete`). Phase 1 skipped per `CR-003`.
- **Phase 5 Live ZCU102 Results (`d=3, r=6, p=0.005, 1000 shots`):**
  - `PyMatching baseline: 30/1000 errors (LER = 0.03000)`
  - `Hardware ZCU102 UF:  30/1000 errors (LER = 0.03000) in 0.60s`
  - `Decode cycles: mean=4770.0, max=8236` (at 100 MHz: `47.7 us` mean, `82.4 us` max)
  - Bitstream: `vivado/bitstreams/qec_phase5.bit` (`WNS = 0.000 ns`, `TNS = 0.000 ns`, `49,803` LUTs / `18.17%`, `48,992` FFs / `8.94%`).

## What Is In Progress
- Starting Phase 6 (`phase-6-sliding-window`):
  - `rtl/round_injector.v` (configurable `T_round` pacing)
  - `rtl/window_controller.v` (BRAM ring buffer, `commit + buffer` sliding windows, queue depth, overflow protection)
  - `rtl/perf_counters.v` (decode cycles, queue depth, reaction time, deadline-miss flags)
  - `tb/tb_window_stream.v` (pure Verilog `xsim` testbench for streaming, bounded queue below capacity, queue growth above capacity, and overflow).

## Exact Next Steps
1. User runs `tb/tb_window_stream.v` in Vivado 2024.2 `xsim` per `vivado/PHASE6_GUI_INSTRUCTIONS.md` and shares the summary line.
2. Verify Phase 6 exit gate, merge `phase-6-sliding-window` to `main`, and start Phase 7 (correlated second pass).
