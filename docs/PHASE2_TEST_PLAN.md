# Phase 2 — Verification and Test Plan (Vivado `xsim`)

**Date:** 2026-12-15 12:08:58 +0530
**Simulator:** Vivado 2024.2 `xsim` (pure SystemVerilog self-checking testbenches; no software golden model per CR-003).

## 1. Verification Principles

Because the standalone software golden model is omitted (`CR-003`), every `xsim` testbench verifies correctness using:
1. **Known-answer directed tests** (hand-verified small graphs and exact expected corrections/observable flips).
2. **Algorithmic invariant checkers** in SystemVerilog:
   - Every cluster without boundary contact ends with `even` parity.
   - The peeled correction edge set `C` produces a syndrome **identical** to the input defect vector (`XOR` of endpoints of all `e in C` equals `input_defects` on all non-boundary nodes).
   - No cycle exists in the spanning forest.
   - `pred_obs` equals the `XOR` of `obs_mask[e]` for all `e in C`.
3. **Stim-generated circuit-level test vectors** (from Phase 4 onward) loaded via `$readmemh` into `xsim` testbenches.
4. **Statistical validation on hardware** (Phases 5–9) against PyMatching on identical Stim syndromes.

## 2. Test Suite Matrix

| Phase | Testbench | Directed Cases | Random Cases | Pass Criterion |
|---|---|---|---|---|
| **3** | `tb_uf_core_plain` | Zero defects, 1 defect (boundary peel), 2 adjacent defects, 2 distant defects, long merge chain, simultaneous ties, max-defect stress | 1,000+ random `d = 3` and `d = 5` syndrome patterns | 100% syndrome-cancellation & invariant pass, 0 timeouts |
| **4** | `tb_uf_core_weighted` | Unequal weights choosing lower-weight path over shorter-hop higher-weight path; runtime graph reload (`d = 3` -> `d = 5` without resynthesis) | 1,000+ Stim circuit-level `d = 3, 5` shots | 100% invariant pass; both graphs decoded cleanly |
| **6** | `tb_window_stream` | First-window, middle-window, last-window boundaries; `T_round` below/above capacity; queue overflow flag | 500+ multi-round streaming shots | Bounded queue below capacity, growth above capacity, counters match TB cycle timer |
| **7** | `tb_uf_correlated` | Correlated X/Z partner reweighting flips ambiguous tie in pass 2; runtime mode switch (`0 -> 1 -> 2`) | 500+ Stim circuit-level shots | 100% invariant pass across all 3 modes |
