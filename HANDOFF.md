# Handoff

**Last updated:** 2026-12-15 12:04:26 +0530

## Current Phase
- **Phase 0 Complete** -> Ready to start **Phase 2 (Architecture and interface specification)** (Phase 1 skipped per CR-003).

## What Is Finished
- **Pre-Phase 0:** Local repo initialized (`0546676`), plan reframed without golden model (`e5e520a`), `gh` CLI v2.107.0 installed in `~/.local/bin/gh`.
- **Phase 0 (`phase-0-foundations`):**
  - Installed `stim` 1.16.0, `pymatching` 2.4.0, `numpy` 2.5.5, `matplotlib` 3.11.2.
  - Ran `scripts/phase0_stim_pymatching.py` (`d = 3, 5, 7`, 20k shots/point); observed threshold crossing near `p ≈ 0.006–0.007`. Saved `docs/phase0_ler_results.csv` and `docs/phase0_ler_curve.png`.
  - Completed literature review & positioning check in `docs/PHASE0_LITERATURE_REVIEW.md`.
  - Completed XCZU9EG datasheet resource capacity estimate in `docs/ZU9EG_RESOURCE_ESTIMATE.md`.

## What Is In Progress
- Waiting for user to create/push `kiranvishal24/QuantumErrorCorrection` from their host terminal (since sandbox isolates `/home/magiclab/.config/gh` and `/home/magiclab/.ssh`).

## Exact Next Steps
1. User pushes local repo to GitHub (`gh repo create kiranvishal24/QuantumErrorCorrection --public --source=. --remote=origin --push` and `git push --tags`).
2. Tag `phase-2-start`, branch `phase-2-architecture`, and execute Phase 2 (extract real Stim DEM sizes for `d = 3, 5, 7, 11`, finalise module boundaries/handshakes, register map, packet formats, node/edge table formats, shared header, BRAM budget, and paper trace).

## Open Questions Waiting on User
- None for Phase 2 start (only running the GitHub repo creation/push command from your host terminal).

## Environment Details
- **Host OS:** Linux Ubuntu (same machine runs software tools and Vivado 2024.2).
- **Board:** Xilinx ZCU102 (Zynq UltraScale+ ZU9EG); Vivado board files installed.
- **PS OS:** Ubuntu on ARM Cortex-A53.
- **FPGA Tools:** Vivado 2024.2 (GUI only — **no Tcl scripts or batch flows**), Vitis 2024.2 installed.
- **Simulator:** Vivado `xsim` (no software golden model; self-checking SV testbenches).
- **Python packages (in snap local site-packages):** `stim` 1.16.0, `pymatching` 2.4.0, `numpy` 2.5.5, `matplotlib` 3.11.2.
