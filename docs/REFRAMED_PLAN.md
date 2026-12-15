# Reframed Project Plan (No Golden Model — CR-003)

This document records the active phase plan and verification criteria after **CR-003** (approved 2026-12-15 11:28:30 +0530), which removes the standalone software golden model and `/model` directory from the project. All RTL verification is performed directly in **Vivado `xsim`** using self-checking SystemVerilog testbenches, supplemented by **Stim** test-vector generation (when needed) and **PyMatching** statistical validation on hardware in Phases 5–9.

## Active Phases and Exit Gates

### Phase 0 — Foundations and literature check
- **Tasks:** Literature survey (Union-Find, Helios, window decoding, Riverlane, ZCU102/mid-size Zynq decoders); install and run Stim and PyMatching; confirm ZU9EG resources from the datasheet.
- **Exit gate:**
  - Stim + PyMatching logical-error-rate curve reproduced for `>= 2` code distances.
  - Positioning statement (Section 3.2 of the technical document) reviewed against literature.
  - Written ZU9EG resource-capacity estimate from the datasheet.

### Phase 1 — Skipped (CR-003)
- Removed per user instruction (`CR-003`). Weight quantisation and window-size defaults are instead documented and justified in Phase 2 using Stim DEM analysis.

### Phase 2 — Architecture and interface specification
- **Tasks:** Define module boundaries and handshakes; define node, edge, syndrome packet, register map, and result packet formats; compute BRAM budget from real Stim DEM sizes; choose sequential sweep-based starting core; define shared PS/TB header; define `xsim` test plan, tie-breaking rules, weight width, and window defaults.
- **Exit gate:**
  - Design review confirms every module's inputs, outputs, and timing handshakes are specified.
  - Memory budget shows target distances fit in ZU9EG BRAM with margin based on real DEM sizes.
  - Step-by-step paper trace of a small syndrome example through the specified hardware produces a valid minimum-weight Union-Find correction.

### Phase 3 — Union-Find core v1 (plain, small distance)
- **Tasks:** Implement memories, initialisation, growth, merge/find with path halving, stop test, and peeling in pure Verilog/SystemVerilog RTL; build self-checking `xsim` testbenches for `d = 3` and `d = 5` code-capacity syndromes (directed edge cases + large randomised sets checking parity cancellation, spanning-forest validity, and known-answer cases).
- **Exit gate:**
  - Zero mismatches/failures in Vivado `xsim` across all directed and randomised tests for `d = 3` and `d = 5`.
  - Vivado synthesis succeeds with resource and timing reports recorded.

### Phase 4 — Weighted growth and runtime graph loading
- **Tasks:** Add integer weights to growth logic; implement runtime graph table loading via AXI-Lite; support circuit-level DEMs and multi-detector decomposition rules; extend `xsim` tests to phenomenological and circuit-level syndromes (generated via Stim).
- **Exit gate:**
  - All directed and random circuit-level `xsim` tests pass with valid syndrome-consistent corrections.
  - The same synthesised design decodes `>= 2` different graphs (e.g. `d = 3` and `d = 5`) after table reload without resynthesis.
  - Updated Vivado resource and timing reports recorded.

### Phase 5 — PS to PL integration and closed loop on the board
- **Tasks:** Build Vivado 2024.2 GUI block design (Zynq PS, AXI DMA, AXI-Lite, core); write Linux userspace/UIO control program on PS (Ubuntu); implement Stim pipeline, table generation, DMA transfers, checker, and PyMatching baseline on PS.
- **Exit gate:**
  - Hardware logical error rate on ZCU102 shows expected distance-scaling / threshold trend and is documented against PyMatching on identical syndromes.
  - One-command PS script runs the loop from Stim sampling to result display.
  - Bitstream committed to git.

### Phase 6 — Sliding-window streaming, round injector and backlog instrumentation
- **Tasks:** Implement round injector (`T_round`), window controller (`commit + buffer` ring buffer + queue), first/last-window boundaries, overflow protection, and performance counters.
- **Exit gate:**
  - Windowed `xsim` testbench passes directed first/middle/last window and random streaming tests.
  - Counter readings agree with an independent measurement (`xsim` timer or ILA) within defined tolerance.
  - Input rate below capacity shows bounded queue; rate above capacity shows queue growth; overflow is flagged cleanly.

### Phase 7 — Correlated second pass
- **Tasks:** Implement reweighting unit and second-pass control; verify in `xsim` and on ZCU102; measure latency and resource cost.
- **Exit gate:**
  - Directed and random `xsim` tests pass for correlated mode.
  - Runtime mode selection (plain, weighted, correlated) works from PS without resynthesis.
  - Correlated mode improves logical error rate over weighted mode on identical board data.

### Phase 8 — Scale-up and optimisation
- **Tasks:** Profile decode cycles; raise clock and close timing; optimise memory banking / event-driven growth; push `d` until resource or timing limit is reached.
- **Exit gate:**
  - Full `xsim` regression passes after every optimisation.
  - Before/after resource, timing, and latency numbers recorded.
  - Maximum supported `d` and limiting resource documented.

### Phase 9 — Characterisation campaign
- **Tasks:** Run accuracy sweeps, throughput sweeps, overload tests, window sensitivity tests, latency histograms, and scaling studies; compare against PyMatching on identical syndromes.
- **Exit gate:**
  - Every reported number has a stated shot count and confidence interval.
  - Scripted PS campaign reproduces figures within statistical tolerance on the same bitstream.
  - Threshold plots, latency distributions, and backlog curves complete for all target distances and modes; anomalies explained.

### Phase 10 — Optional extensions (post-Phase 9)
- Bounded worst-case latency, erasure input, other codes, or parallel windows/cores — each verified with `xsim` testbenches and documented cost/benefit.

### Phase 11 — Demonstration, packaging and documentation
- **Tasks:** Live visual demo, documented Vivado GUI + PS run flow, user/design docs, results report, pinned versions.
- **Exit gate:**
  - Clean-clone reproduction of PS figures and documented Vivado GUI rebuild steps.
  - Cold-start demo runs end to end.
  - Results report uses Section 3 positioning wording.
