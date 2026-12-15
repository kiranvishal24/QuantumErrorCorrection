# QuantumErrorCorrection

Closed-loop surface-code quantum error-correction (QEC) decoding platform on a Xilinx ZCU102 (Zynq UltraScale+ ZU9EG), implementing a weighted Union-Find decoder with sliding-window streaming, an optional correlated second pass, and a PS (ARM Cortex-A53, Ubuntu) side for Stim sampling, DMA control, checking, and statistics.

## Resuming Work

- Read [HANDOFF.md](HANDOFF.md) for the current phase, environment details, and exact next steps.
- Review [docs/PHASE_STATUS.md](docs/PHASE_STATUS.md) for phase exit-gate status and evidence.
- Review [logs/WORKLOG.md](logs/WORKLOG.md), [logs/DECISIONS.md](logs/DECISIONS.md), and [logs/CHANGE_REQUESTS.md](logs/CHANGE_REQUESTS.md) for chronological history, design decisions, and approved plan changes.
- Baseline design plan: `../QEC_Union_Find_ZCU102_Technical_Document.md` (local reference).

## Repository Layout

- `docs/` — Design documents, specifications, phase status, results report
- `rtl/` — Pure Verilog/SystemVerilog RTL sources
- `tb/` — Testbenches, directed/random tests, Vivado xsim regression flows
- `vivado/` — Vivado 2024.2 GUI step-by-step instructions, constraints (`.xdc`), block design sources, bitstreams
- `ps/` — ARM Linux control program, Stim pipeline, checker, baselines
- `demo/` — Live visualisation
- `scripts/` — Software build, run, and figure-generation scripts (Python/shell/C++)
- `logs/` — Append-only `WORKLOG.md`, `DECISIONS.md`, `CHANGE_REQUESTS.md`

*(Per user decision, `/model`, `/hls`, and `/data` are omitted from the repository.)*

## Running Software Tests

Software tests and Stim/PyMatching baselines will be documented here as they are added in Phase 0 and Phase 5.
