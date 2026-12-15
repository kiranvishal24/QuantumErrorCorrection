# Phase Status

| Phase | Name | Status | Gate Passed Date | Evidence |
|---|---|---|---|---|
| 0 | Foundations and literature check | Passed | 2026-12-15 12:04:26 +0530 | `scripts/phase0_stim_pymatching.py`, `docs/phase0_ler_curve.png`, `docs/PHASE0_LITERATURE_REVIEW.md`, `docs/ZU9EG_RESOURCE_ESTIMATE.md` |
| 1 | Software reference (golden) model | Skipped (CR-003) | 2026-12-15 11:28:30 +0530 | Removed per CR-003; see `docs/REFRAMED_PLAN.md` |
| 2 | Architecture and interface specification | Passed | 2026-12-15 12:09:58 +0530 | `docs/PHASE2_ARCHITECTURE_SPEC.md`, `docs/PHASE2_MEMORY_BUDGET.md`, `docs/PHASE2_PAPER_TRACE.md`, `rtl/qec_uf_defs.vh`, `ps/qec_uf_defs.h` |
| 3 | Union-Find core v1 (plain, small distance) | Passed | 2026-12-15 14:32:24 +0530 | `xsim`: `2009 tests, 0 failures` (`tb/tb_uf_core_plain.v`); `synth_1`: 0 errors, 51,523 LUTs (18.80%), 47,724 FFs (8.71%) (`vivado/reports/phase3_synth_util.rpt`) |
| 4 | Weighted growth and runtime graph loading | In progress | — | `rtl/uf_axi_ctrl.v`, `rtl/uf_top.v`, `tb/tb_uf_core_weighted.v`, `scripts/dem_to_tables.py`, `vivado/constraints/zcu102_clk.xdc`; awaiting Vivado `xsim` + synthesis |
| 5 | PS to PL integration and closed loop on the board | Not started | — | — |
| 6 | Sliding-window streaming, round injector and backlog instrumentation | Not started | — | — |
| 7 | Correlated second pass | Not started | — | — |
| 8 | Scale-up and optimisation | Not started | — | — |
| 9 | Characterisation campaign | Not started | — | — |
| 10 | Optional extensions (post-Phase 9) | Not started | — | — |
| 11 | Demonstration, packaging and documentation | Not started | — | — |
