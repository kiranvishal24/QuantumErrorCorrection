# Phase 2 — Architecture and Interface Specification

**Date:** 2026-12-15 12:08:58 +0530
**Baseline:** `QEC_Union_Find_ZCU102_Technical_Document.md` + `docs/REFRAMED_PLAN.md` (CR-003)

---

## 1. Starting Core Organisation & Algorithmic Rules

- **Core organisation (Phase 3–7):** Single sequential sweep-based Union-Find core with BRAM-resident node, edge, and adjacency tables.
- **Weight quantisation:** **6-bit unsigned integer weights** (`1..63`). From Stim DEM analysis (`scripts/phase2_dem_sizing.py`), circuit-level `ln((1-p)/p)` weights at `p = 0.005` lie in `[2.75, 6.62]`. Scaling by `4x` (`round(w * 4)`) maps weights to `[11, 27]`, leaving headroom up to `63` and down to `1` for correlated reweighting. In **Plain** mode (`MODE = 0`), every edge uses effective weight `2` (or `1`).
- **Window defaults:** `WIN_COMMIT = d`, `WIN_BUFFER = d` (total window depth `2d` rounds).
- **Deterministic growth & tie-breaking order:**
  1. **Growth step:** Sweep `node_id = 0 .. NUM_NODES - 1` in ascending order. For each node whose cluster root (`find(node_id)`) is `odd` and `not boundary_touched`, iterate its adjacency entries `adj[adj_offset .. adj_offset + degree - 1]` in ascending index order. If an incident edge `e` is not yet fully grown (`growth[e] < eff_weight[e]`), increment `growth[e]` by `1` (or `2` if both endpoints are in distinct active odd clusters — handled cleanly by incrementing per active endpoint and saturating at `eff_weight[e]`, or tracking half-steps; specifically: each active odd cluster contributes `+1` per sweep along its boundary edges, and internal edges between two nodes of the *same* cluster are skipped because `find(u) == find(v)`).
  2. **Merge step:** Immediately (or in the merge sweep `e = 0 .. NUM_EDGES - 1` in ascending `edge_id` order) for any edge `e` with `growth[e] >= eff_weight[e]` that is not yet `merged[e]`: mark `merged[e] = 1`, compute `ru = find(node_a)`, `rv = find(node_b)` (using **path halving**: `parent[x] = parent[parent[x]]`), and if `ru != rv`, perform `union(ru, rv)` by **cluster size** (tie-break: smaller root ID becomes new root). Parity updates as `parity[root] = parity[ru] ^ parity[rv]`, and `bnd[root] = bnd[ru] | bnd[rv]`.
  3. **Stop condition:** Repeat grow + merge until no node's root has `(parity[root] == 1 && bnd[root] == 0)`.
  4. **Peeling (spanning-forest + leaf-to-root):**
     - Build a spanning forest over `merged` edges using BFS/DFS stack starting from one root per cluster (if `bnd[root] == 1`, start from a boundary-adjacent node as the forest root so defects peel into the boundary; otherwise start from `root`). Record `parent_edge[v]` and `tree_depth_order` (post-order stack).
     - Pop nodes in reverse discovery order (leaves to root). If `defect[v] == 1` and `v` is not a forest root: emit `corr[parent_edge[v]] = 1`, toggle `defect[v] ^= 1`, and toggle `defect[parent_node] ^= 1`.
  5. **Logical outcome:** XOR `obs_mask[e]` for all edges `e` with `corr[e] == 1` (in sliding-window mode, only if `in_commit[e] == 1`).

---

## 2. Module Boundaries and Handshakes

```
  AXI4-Stream (MM2S)                  AXI4-Lite
         |                                |
         v                                v
+-----------------+              +------------------+
|  Round Injector |              | AXI-Lite Control |
+-----------------+              +------------------+
         | valid/ready (1 round / T_round)     | cfg / table_wr / start
         v                                     v
+-------------------+   window_req/ack   +-------------------+
| Window Controller | <================> |  Graph Memory     |
| (Ring Buffer)     |   defect_vec       |  (Node/Edge/Adj)  |
+-------------------+                    +-------------------+
         |                                     ^
         | core_start / core_done              | rd/wr
         v                                     |
+----------------------------------------------+---+
|              Weighted Union-Find Core            |
|  FSM: IDLE -> INIT -> GROW -> MERGE -> PEEL ->   |
|       DONE (or PASS2_REWEIGHT -> INIT ...)       |
+--------------------------------------------------+
         | corr_valid, corr_obs, corr_in_commit
         v
+---------------------------+     +--------------------+
| Logical-Frame Accumulator | --> |   Result Packer    | --> AXI4-Stream (S2MM)
+---------------------------+     +--------------------+
                                           ^
+---------------------------+              |
|   Performance Counters    | -------------+
+---------------------------+
```

### Key Internal Handshakes
- **AXI-Lite Control <-> Graph Memory:** Synchronous write port (`tbl_sel`, `tbl_addr`, `tbl_wdata`, `tbl_we`) active when `STATUS.busy == 0`.
- **Round Injector -> Window Controller:** Standard `valid` / `ready` / `last` 32-bit word stream; releases one complete round every `ROUND_PERIOD` PL clock cycles (or back-to-back if `ROUND_PERIOD == 0`).
- **Window Controller -> UF Core:** `core_start` (1-cycle pulse) + `win_id`, `shot_id`, `is_first_win`, `is_last_win`; UF Core reads defect bits from Window Controller's active window RAM (`defect_rd_addr` -> `defect_rd_data`) and asserts `core_done` (1-cycle pulse) with `pred_obs` when finished.
- **UF Core -> Logical-Frame Accumulator:** Pulses `commit_obs_valid` with `commit_obs_bit` at the end of `PEEL`. On `is_last_win`, Accumulator outputs the final shot logical flip to Result Packer.
- **UF Core / Window Controller -> Performance Counters:**
  - `decode_cycles`: cycles from `core_start` to `core_done`.
  - `qdepth`: number of complete `commit`-sized round groups waiting in the ring buffer when a window is issued.
  - `reaction_time`: cycles from arrival of the window's last round at the Window Controller to `core_done`.
  - `deadline_miss`: asserted if `decode_cycles > WIN_COMMIT * ROUND_PERIOD`.

---

## 3. Register Map, Table Formats, and Packet Formats

All offsets and bitfields are defined identically in [qec_uf_defs.vh](file:///home/magiclab/kiran/qec/QuantumErrorCorrection/rtl/qec_uf_defs.vh) and [qec_uf_defs.h](file:///home/magiclab/kiran/qec/QuantumErrorCorrection/ps/qec_uf_defs.h):
- **AXI4-Lite Registers:** `CTRL` (`0x000`), `STATUS` (`0x004`), `DISTANCE` (`0x008`), `NUM_NODES` (`0x00C`), `NUM_EDGES` (`0x010`), `WIN_COMMIT` (`0x014`), `WIN_BUFFER` (`0x018`), `ROUND_PERIOD` (`0x01C`), `MODE` (`0x020`), `WEIGHT_SHIFT` (`0x024`), `GRAPH_LOAD_ADDR` (`0x028`), `GRAPH_LOAD_DATA0` (`0x02C`), `GRAPH_LOAD_DATA1` (`0x030`), `CNT_*` (`0x040..0x058`), `REG_LAST_RESULT` (`0x060`).
- **Syndrome Packet (AXI4-Stream MM2S, 32-bit):** Header (`shot_id[15:0]`, `round_idx[23:16]`, `last_round[24]`, `payload_words[31:25]`) followed by `payload_words` 32-bit packed defect words.
- **Result Packet (AXI4-Stream S2MM, 4 x 32-bit words):** `shot_id`/`window_id`, `pred_obs` + flags (`deadline_miss`, `overflow`, `truncated`, `qdepth`), `decode_cycles`, `reaction_time_cycles`.
