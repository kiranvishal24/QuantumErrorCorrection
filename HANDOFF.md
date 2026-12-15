# Handoff

**Last updated:** 2026-12-15 11:30:44 +0530

## Current Phase
- **Pre-Phase 0 / Scaffold Setup** (local repository initialized and plan reframed per CR-003; awaiting GitHub authentication to create/push remote repository).

## What Is Finished
- Read and reviewed `~/kiran/qec/QEC_Union_Find_ZCU102_Technical_Document.md`.
- Initialized local git repository at `/home/magiclab/kiran/qec/QuantumErrorCorrection` on branch `main` with scaffold files and folders (`0546676`).
- Installed GitHub CLI (`gh` v2.107.0) into `~/.local/bin/gh` (user-local snap bin).
- Reframed the project plan in `docs/REFRAMED_PLAN.md` to remove the software golden model across all phases (CR-003 approved).

## What Is In Progress
- Waiting for user's GitHub authentication (`gh auth login` / PAT or token) to create `kiranvishal24/QuantumErrorCorrection` and push `main`.

## Exact Next Steps
1. Authenticate `gh` (or git credential helper) with user's GitHub login, create public repo `kiranvishal24/QuantumErrorCorrection`, and push `main`.
2. Create annotated tag `phase-0-start` and branch `phase-0-foundations`, then execute Phase 0 (literature check, Stim + PyMatching curve, ZU9EG datasheet resource estimate).

## Open Questions Waiting on User
- GitHub authentication/login for `kiranvishal24` (note: interactive browser login via `gh auth login` requires user interaction or a PAT).

## Environment Details
- **Host OS:** Linux Ubuntu (same machine runs software tools and Vivado 2024.2).
- **Board:** Xilinx ZCU102 (Zynq UltraScale+ ZU9EG); Vivado board files installed.
- **PS OS:** Ubuntu on ARM Cortex-A53.
- **FPGA Tools:** Vivado 2024.2 (GUI only — **no Tcl scripts or batch flows**), Vitis 2024.2 installed (pure RTL first; IP/Vitis packaging deferred).
- **Simulator:** Vivado `xsim` (no software golden model; self-checking SV testbenches).
- **GitHub CLI:** `~/.local/bin/gh` v2.107.0 installed locally.
- **GitHub:** `kiranvishal24/QuantumErrorCorrection` (public, no license file). Bitstreams are committed to git.
