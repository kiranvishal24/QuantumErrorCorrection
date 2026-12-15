# Phase 2 — Step-by-Step Hardware Paper Trace

**Date:** 2026-12-15 12:08:58 +0530

This trace walks a concrete 4-node, 5-edge weighted graph through the exact Phase 2 RTL FSM (`INIT -> GROW -> MERGE -> PEEL -> DONE`) to verify correctness before RTL coding.

## 1. Graph & Input Defects

- **Nodes (`NUM_NODES = 4`):** `0, 1, 2, 3` (all `in_commit = 1`).
- **Edges (`NUM_EDGES = 5`):**
  - `e0`: `(0, 1)`, `weight = 2`, `obs = 0`
  - `e1`: `(1, 2)`, `weight = 2`, `obs = 0`
  - `e2`: `(0, 3)`, `weight = 6`, `obs = 1`
  - `e3`: `(2, BOUNDARY)`, `weight = 4`, `obs = 1`
  - `e4`: `(0, BOUNDARY)`, `weight = 4`, `obs = 0`
- **Input defects:** `defect = {0: 1, 1: 0, 2: 1, 3: 0}` (two defects, at nodes `0` and `2`).
  - Minimum-weight correction is `e0 + e1` (total weight `2 + 2 = 4`, `pred_obs = 0 ^ 0 = 0`), rather than boundary path `e4 + e3` (weight `8`) or `e2`+...

## 2. Hardware FSM Trace

1. **`INIT`:**
   - `node 0`: `parent=0, size=1, parity=1, bnd=0, defect=1` (odd, active)
   - `node 1`: `parent=1, size=1, parity=0, bnd=0, defect=0` (even)
   - `node 2`: `parent=2, size=1, parity=1, bnd=0, defect=1` (odd, active)
   - `node 3`: `parent=3, size=1, parity=0, bnd=0, defect=0` (even)
   - All `growth[0..4] = 0`, `merged[0..4] = 0`, `corr[0..4] = 0`.
2. **Iteration 1 — `GROW`:**
   - Sweep `node = 0` (root `0` is odd, `bnd=0`): incident edges `e0` (`growth[0]: 0->1`), `e2` (`growth[2]: 0->1`), `e4` (`growth[4]: 0->1`).
   - Sweep `node = 1` (root `1` is even): skipped.
   - Sweep `node = 2` (root `2` is odd, `bnd=0`): incident edges `e1` (`growth[1]: 0->1`), `e3` (`growth[3]: 0->1`).
   - Sweep `node = 3` (root `3` is even): skipped.
3. **Iteration 1 — `MERGE`:**
   - No edge has `growth[e] >= weight[e]` yet. Odd clusters remain (`0` and `2`). Loop to Iteration 2.
4. **Iteration 2 — `GROW`:**
   - Sweep `node = 0`: `growth[0]: 1->2` (full!), `growth[2]: 1->2`, `growth[4]: 1->2`.
   - Sweep `node = 2`: `growth[1]: 1->2` (full!), `growth[3]: 1->2`.
5. **Iteration 2 — `MERGE`:**
   - `e0 (0, 1)` is full (`growth[0] == 2`): `union(0, 1)` -> `root = 0`, `size[0] = 2`, `parity[0] = 1 ^ 0 = 1`.
   - `e1 (1, 2)` is full (`growth[1] == 2`): `find(1) = 0`, `find(2) = 2`; `union(0, 2)` -> `root = 0`, `size[0] = 3`, `parity[0] = 1 ^ 1 = 0`.
   - `e2, e3, e4` not full.
   - **Stop check:** All clusters now have `parity == 0` (`root 0` has `parity=0`, `node 3` has `parity=0`). Exit `GROW/MERGE` loop!
6. **`PEEL`:**
   - Spanning forest from `root = 0` over `merged` edges `{e0, e1}`:
     - Discovery order: `0` (root), `1` (`parent_edge=e0`), `2` (`parent_edge=e1`).
   - Reverse post-order (leaves to root):
     - Pop `2`: `defect[2] == 1` -> emit `corr[e1] = 1`, `defect[2] = 0`, `defect[1] ^= 1` (`defect[1] = 1`).
     - Pop `1`: `defect[1] == 1` -> emit `corr[e0] = 1`, `defect[1] = 0`, `defect[0] ^= 1` (`defect[0] = 0`).
     - Root `0`: `defect[0] == 0` -> done.
7. **`DONE`:**
   - Correction: `{e0, e1}` (total weight `4`), all defects cancelled (`defect[0..3] = 0`).
   - `pred_obs = obs[e0] ^ obs[e1] = 0 ^ 0 = 0`. Matches expected minimum-weight Union-Find result.
