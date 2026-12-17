# Design Decisions

All project design and process decisions are recorded here with timestamps and approval.

---

## DEC-001 — Vivado GUI Only (No Tcl Scripts or Batch Flows)
- **Date:** 2026-12-15 11:23:37 +0530
- **Options considered:**
  1. Tcl block-design and batch build scripts (as described in Section 18.2 of the technical document).
  2. Vivado 2024.2 GUI only, with step-by-step GUI instructions documented in the repo and executed by the user.
- **Choice made:** Option 2 — Vivado 2024.2 GUI only. No `.tcl` files or Tcl console/batch scripts will be created.
- **Approved by:** User (initial project instructions).

## DEC-002 — Repository Hosting, Visibility, License, and Local Path
- **Date:** 2026-12-15 11:23:37 +0530
- **Choice made:** Public GitHub repository `kiranvishal24/QuantumErrorCorrection`, no license file, local clone at `/home/magiclab/kiran/qec/QuantumErrorCorrection`.
- **Approved by:** User (2026-12-15).

## DEC-003 — Bitstreams Under Version Control
- **Date:** 2026-12-15 11:23:37 +0530
- **Options considered:**
  1. Exclude `.bit`/`.bin` from git and store as release assets.
  2. Commit bitstreams directly in the git repository.
- **Choice made:** Option 2 — Commit bitstreams to git so they are always accessible in version control.
- **Approved by:** User (2026-12-15).

## DEC-004 — Pure RTL, Vivado xsim Only, No HLS/Vitis IP Initially
- **Date:** 2026-12-15 11:23:37 +0530
- **Choice made:** Pure Verilog/SystemVerilog RTL in `rtl/`, simulated in Vivado `xsim`. Do not use HLS or Vitis IP packaging at the beginning. Omit `/model`, `/hls`, and `/data` from the repository scaffold.
- **Approved by:** User (2026-12-15).

## DEC-005 — Phase Gate Approval Policy
- **Date:** 2026-12-15 11:23:37 +0530
- **Choice made:** No need to pause for user approval at the end of every phase when following the baseline plan; however, any proposed change to the baseline plan must be logged in `logs/CHANGE_REQUESTS.md` and approved by the user before implementation.
- **Approved by:** User (2026-12-15).

## DEC-006 — Remove Software Golden Model Across Project
- **Date:** 2026-12-15 11:30:44 +0530
- **Choice made:** Remove Phase 1 (software golden model) and all golden-model co-simulation gates; verify RTL directly in Vivado `xsim` with self-checking SystemVerilog testbenches, using Stim for test vectors and PyMatching as the PS-side statistical baseline in Phases 5–9.
- **Approved by:** User (2026-12-15 11:28:15 +0530).

## DEC-007 — Pure Verilog (.v / .vh) Only, No SystemVerilog (.sv)
- **Date:** 2026-12-15 14:07:34 +0530
- **Choice made:** All RTL and testbench sources across the entire project must be pure Verilog-2001 (`.v` / `.vh`), not SystemVerilog (`.sv`).
- **Approved by:** User (2026-12-15 14:07:22 +0530).

## DEC-008 — AXI4-Lite Defect-Load Fallback for `CONFIG_STRICT_DEVMEM=y`
- **Date:** 2026-12-17 11:44:57 +0530
- **Choice made:** Add `REG_DEFECT_ADDR` (`0x034`) and `REG_DEFECT_DATA` (`0x038`) to `uf_axi_ctrl.v` and `uf_pl_top.v` so Phase 5 single-shot closed-loop runs work over `0xA0010000` without requiring `/dev/mem` RAM `mmap`.
- **Approved by:** Phase 5 operational requirement on ZCU102 Ubuntu (`CONFIG_STRICT_DEVMEM=y`).
