# Phase Status

| Phase | Name | Status | Gate Passed Date | Evidence |
|---|---|---|---|---|
| 0 | Foundations and literature check | Passed | 2026-12-15 12:04:26 +0530 | `scripts/phase0_stim_pymatching.py`, `docs/phase0_ler_curve.png`, `docs/PHASE0_LITERATURE_REVIEW.md`, `docs/ZU9EG_RESOURCE_ESTIMATE.md` |
| 1 | Software reference (golden) model | Skipped (CR-003) | 2026-12-15 11:28:30 +0530 | Removed per CR-003; see `docs/REFRAMED_PLAN.md` |
| 2 | Architecture and interface specification | Passed | 2026-12-15 12:09:58 +0530 | `docs/PHASE2_ARCHITECTURE_SPEC.md`, `docs/PHASE2_MEMORY_BUDGET.md`, `docs/PHASE2_PAPER_TRACE.md`, `rtl/qec_uf_defs.vh`, `ps/qec_uf_defs.h` |
| 3 | Union-Find core v1 (plain, small distance) | In progress | — | `rtl/uf_core.sv`, `tb/tb_uf_core_plain.sv`, `vivado/PHASE3_GUI_INSTRUCTIONS.md`; awaiting user Vivado `xsim` + synthesis run |
| 4 | Weighted growth and runtime graph loading | Not started | — | — |
| 5 | PS to PL integration and closed loop on the board | Not started | — | — |
| 6 | Sliding-window streaming, round injector and backlog instrumentation | Not started | — | — |
| 7 | Correlated second pass | Not started | — | — |
| 8 | Scale-up and optimisation | Not started | — | — |
| 9 | Characterisation campaign | Not started | — | — |
| 10 | Optional extensions (post-Phase 9) | Not started | — | — |
| 11 | Demonstration, packaging and documentation | Not started | — | — |
