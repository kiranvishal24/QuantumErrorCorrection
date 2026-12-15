# Handoff

**Last updated:** 2026-12-15 11:23:37 +0530

## Current Phase
- **Pre-Phase 0 / Scaffold Setup** (local repository initialized; awaiting GitHub remote push and Phase 1 verification clarification).

## What Is Finished
- Read and reviewed `~/kiran/qec/QEC_Union_Find_ZCU102_Technical_Document.md`.
- Collected user answers on repository configuration, tooling, and workflow.
- Initialized local git repository at `/home/magiclab/kiran/qec/QuantumErrorCorrection` on branch `main` with scaffold files and folders.

## What Is In Progress
- Waiting for user's GitHub credentials/method (or remote repo creation) to push the initial scaffold commit to `https://github.com/kiranvishal24/QuantumErrorCorrection`.
- Waiting for user confirmation on how to handle Phase 1 (golden model) and bit-exact verification in Phases 3–7 given the instruction to omit the golden model and `/model`.

## Exact Next Steps
1. Push the initial scaffold commit on `main` to `https://github.com/kiranvishal24/QuantumErrorCorrection`.
2. Receive user's decision on Phase 1 / verification strategy.
3. Create annotated tag `phase-0-start` and branch `phase-0-foundations`, then begin Phase 0 (literature check, Stim + PyMatching setup, ZU9EG datasheet resource estimate).

## Open Questions Waiting on User
1. GitHub authentication/push method (create empty repo `kiranvishal24/QuantumErrorCorrection` and provide PAT via credential helper, or push from user's terminal).
2. How to handle Phase 1 (golden model) and the Phase 3–7 bit-exact verification gates now that `/model` and a standalone golden model are omitted.

## Environment Details
- **Host OS:** Linux Ubuntu (same machine runs software tools and Vivado 2024.2).
- **Board:** Xilinx ZCU102 (Zynq UltraScale+ ZU9EG); Vivado board files installed.
- **PS OS:** Ubuntu on ARM Cortex-A53.
- **FPGA Tools:** Vivado 2024.2 (GUI only — **no Tcl scripts or batch flows**), Vitis 2024.2 installed (pure RTL first; IP/Vitis packaging deferred).
- **Simulator:** Vivado `xsim`.
- **Vivado GUI Workflow:** Agent writes step-by-step GUI instructions; user executes them in Vivado GUI and saves/points to reports/logs on the local machine for the agent to read.
- **GitHub:** `kiranvishal24/QuantumErrorCorrection` (public, no license file). Bitstreams are committed to git.
