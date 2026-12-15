# Change Requests

Proposed and approved deviations from `QEC_Union_Find_ZCU102_Technical_Document.md`.

---

## CR-001 — Remove Tcl Scripts and One-Command FPGA Build Flow
- **Date:** 2026-12-15 11:23:37 +0530
- **Status:** Approved
- **Change:** Prohibit `.tcl` scripts and Tcl batch-mode flows; perform all Vivado 2024.2 work in the GUI using documented step-by-step instructions.
- **Impact:** Conflicts with Section 18.2 (`/vivado: block design scripts`) and Phase 11's one-command FPGA rebuild goal. Reproducibility in Phase 11 will rely on documented GUI steps and committed Vivado sources/bitstreams.
- **User response:** Approved in initial instructions (2026-12-15).

## CR-002 — Omit `/model`, `/hls`, and `/data` from Repository Layout
- **Date:** 2026-12-15 11:23:37 +0530
- **Status:** Approved
- **Change:** Omit `/model`, `/hls`, and `/data` from the Section 18.2 folder structure; use pure RTL without HLS.
- **Impact:** Simplifies repository layout; `logs/` added at repository root.
- **User response:** Approved by user (2026-12-15 11:20:03 +0530).

## CR-003 — Omit Software Golden Model (Use Vivado xsim Directly)
- **Date:** 2026-12-15 11:23:37 +0530
- **Status:** Approved (2026-12-15 11:28:30 +0530)
- **Change:** User instructed: `"no need of the golden model thing in the whole project - remove the parts where the golden model comes in ) and reframe the plan accordingly."`
- **Impact:** Removes Phase 1 (Software reference / golden model) and replaces golden-model bit-exact comparison gates in Phases 3–8 and 10 with self-checking SystemVerilog testbenches in Vivado `xsim`, Stim test-vector generation where needed, and PyMatching statistical comparison on hardware in Phases 5–9. See `docs/REFRAMED_PLAN.md`.
- **User response:** Approved by user (2026-12-15 11:28:15 +0530).
