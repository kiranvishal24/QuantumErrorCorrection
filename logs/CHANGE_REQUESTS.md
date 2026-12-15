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
- **Status:** Pending user confirmation on Phase 1 & verification impact
- **Change:** User stated `"no need of golden model , for now vivado xsim is enough"`.
- **Impact:** Affects Phase 1 (Software reference / golden model) and the bit-exact golden-model co-simulation exit gates in Phases 3, 4, 5, 6, 7, and 8.
- **Options:**
  1. Skip Phase 1 and verify RTL in `xsim` via self-checking SystemVerilog testbenches + Stim/PyMatching statistical checks in Phase 5+.
  2. Keep a minimal Python/Stim test-vector generator in `tb/` or `ps/` without a full bit-exact Union-Find golden model.
- **Recommendation:** Option 1 (with minimal Stim test-vector scripts in `tb/` when needed for circuit-level syndromes).
