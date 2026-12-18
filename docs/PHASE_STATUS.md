# Phase Status

| Phase | Name | Status | Gate Passed Date | Evidence |
|---|---|---|---|---|
| 0 | Foundations and literature check | Passed | 2026-12-15 12:04:26 +0530 | `scripts/phase0_stim_pymatching.py`, `docs/phase0_ler_curve.png`, `docs/PHASE0_LITERATURE_REVIEW.md`, `docs/ZU9EG_RESOURCE_ESTIMATE.md` |
| 1 | Software reference (golden) model | Skipped (CR-003) | 2026-12-15 11:28:30 +0530 | Removed per CR-003; see `docs/REFRAMED_PLAN.md` |
| 2 | Architecture and interface specification | Passed | 2026-12-15 12:09:58 +0530 | `docs/PHASE2_ARCHITECTURE_SPEC.md`, `docs/PHASE2_MEMORY_BUDGET.md`, `docs/PHASE2_PAPER_TRACE.md`, `rtl/qec_uf_defs.vh`, `ps/qec_uf_defs.h` |
| 3 | Union-Find core v1 (plain, small distance) | Passed | 2026-12-15 14:32:24 +0530 | `xsim`: `2009 tests, 0 failures` (`tb/tb_uf_core_plain.v`); `synth_1`: 0 errors, 51,523 LUTs (18.80%), 47,724 FFs (8.71%) (`vivado/reports/phase3_synth_util.rpt`) |
| 4 | Weighted growth and runtime graph loading | Passed | 2026-12-15 14:48:53 +0530 | `xsim`: `202 tests, 0 failures` (`tb/tb_uf_core_weighted.v`, `d=3` + runtime reload `d=5` Stim DEMs); `synth_1`: 0 errors, 52,419 LUTs (19.13%), 48,068 FFs (8.77%) (`vivado/reports/phase4_synth_util.rpt`) |
| 5 | PS to PL integration and closed loop on the board | Passed | 2026-12-18 12:21:31 +0530 | ZCU102 live run (`d=3, r=6, 1000 shots`): HW UF `30/1000` (`LER=0.03000`) == PyMatching `30/1000` (`LER=0.03000`), mean `4770.0` cycles, max `8236` cycles; `qec_phase5.bit` (`WNS=0.000 ns`) |
| 6 | Sliding-window streaming, round injector and backlog instrumentation | Passed | 2026-12-18 14:16:54 +0530 | `xsim` (`tb/tb_window_stream.v`): `wins=6 max_q=3 misses=4 failures=0` (`439,425 ns`) |
| 7 | Correlated second pass | Passed | 2026-12-18 14:45:06 +0530 | `xsim` (`tb/tb_uf_correlated.v`): `plain=1(67 cyc) weighted=1(88 cyc) corr=0(152 cyc) failures=0` |
| 8 | Scale-up and optimisation | In progress | — | `docs/PHASE8_SCALING_REPORT.md`, `vivado/constraints/zcu102_clk.xdc` (150 MHz); awaiting Vivado `synth_1` + regression |
| 9 | Characterisation campaign | Not started | — | — |
| 10 | Optional extensions (post-Phase 9) | Not started | — | — |
| 11 | Demonstration, packaging and documentation | Not started | — | — |
