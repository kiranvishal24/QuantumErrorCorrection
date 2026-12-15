# Phase 4 — Circuit-Level DEM Decomposition & Weight Quantisation Rules

**Date:** 2026-12-15 14:32:24 +0530
**Generator script:** `scripts/dem_to_tables.py`

## 1. Multi-Detector Error Decomposition Rule

Circuit-level Stim detector error models (`surface_code:rotated_memory_z`) contain hyperedges (error mechanisms firing 3 or 4 detectors, e.g., Y-type data or hook errors). We use Stim's graphlike decomposition:

1. Generate the DEM with `circuit.detector_error_model(decompose_errors=True)`.
2. Split each decomposed `error(p) ... ^ ...` instruction at `^` separators into 1-detector (boundary) and 2-detector graphlike components.
3. Combine parallel components sharing the same `(sorted_nodes, obs_mask)` key using independent-XOR probability accumulation:
   `p_new = p_old * (1 - p) + p * (1 - p_old)`.

## 2. 6-Bit Integer Weight Quantisation

For each merged graph edge with probability `p`:
- Log-odds weight: `w = ln((1 - p) / p)`
- 6-bit integer quantisation: `w_int = clamp(round(4.0 * w), 1, 63)`

At `p = 0.005`, `w_int` spans `[12, 26]` for `d = 3` and `[11, 26]` for `d = 5`, leaving headroom up to `63` and down to `1` for Phase 7 correlated reweighting.
