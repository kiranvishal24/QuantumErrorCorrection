# Phase 2 — Memory Budget (From Real Stim DEMs)

**Date:** 2026-12-15 12:08:58 +0530
**Tool:** `scripts/phase2_dem_sizing.py` (`surface_code:rotated_memory_z`, `p = 0.005`, `decompose_errors=True`)

## 1. Measured Stim DEM Sizes (`rounds = 2d` window)

| Distance `d` | Window Rounds (`2d`) | Nodes (Detectors) | Total Edges | 2-Det Edges | Boundary Edges | Max Degree | Weight Range `ln((1-p)/p)` |
|---|---|---|---|---|---|---|---|
| **3** | 6 | 48 | 174 | 126 | 48 | 8 | 2.90 – 6.62 |
| **5** | 10 | 240 | 1,062 | 930 | 132 | 12 | 2.75 – 6.62 |
| **7** | 14 | 672 | 3,238 | 2,982 | 256 | 12 | 2.75 – 6.62 |
| **11** | 22 | 2,640 | 13,758 | 13,134 | 624 | 12 | 2.75 – 6.62 |

## 2. BRAM Budget at Maximum Compile-Time Capacity (`4096` nodes, `16384` edges, `32768` adj entries)

| Memory | Depth | Width (bits) | Total Bits | BRAM36 Blocks (36 Kb each) | Notes |
|---|---|---|---|---|---|
| **Node Static Table** | 4,096 | 21 | 86,016 | 3 | `adj_offset[14:0]`, `degree[4:0]`, `in_commit[0]` |
| **Node UF Dynamic State** | 4,096 | 27 | 110,592 | 4 | `parent[11:0]`, `size[11:0]`, `parity[0]`, `bnd[0]`, `defect[0]` |
| **Edge Static Table** | 16,384 | 46 | 753,664 | 22 | `node_a[11:0]`, `node_b[11:0]`, `weight[5:0]`, `obs[0]`, `in_commit[0]`, `partner[13:0]` |
| **Edge Dynamic State** | 16,384 | 8 | 131,072 | 4 | `eff_weight[5:0]` (or `growth[5:0]`), `merged[0]`, `corr[0]` |
| **Adjacency List** | 32,768 | 14 | 458,752 | 14 | `edge_id[13:0]` |
| **Peeling Stack & Forest** | 4,096 | 28 | 114,688 | 4 | `parent_edge[13:0]`, `visited[0]`, `stack_node[11:0]`, `in_tree[0]` |
| **Syndrome Ring Buffer** | 64 rounds x 128 bits | 32 | 8,192 | 1 | Holds up to 64 rounds of `d <= 11` defects |
| **Total PL Core + Window** | — | — | **1.66 Mb** | **52 BRAM36** | Out of **912 BRAM36** on XCZU9EG (**5.7%** utilisation) |

**Conclusion:** Even configured for full **`d = 11` (`2d = 22` rounds)** capacity (`4,096` nodes / `16,384` edges), the entire decoder + window ring buffer uses **~52 BRAM36 blocks (5.7% of the ZU9EG's 912 BRAM36 blocks)**, leaving >94% BRAM margin for AXI DMA FIFOs, ILA debug, and Phase 8/10 scaling.
