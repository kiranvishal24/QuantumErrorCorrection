# Phase 8 — Scale-Up, Profiling & Optimisation Report

**Date:** 2026-12-18 14:48:25 +0530

## 1. Baseline Measurements (100 MHz, `MAX_NODES=512, MAX_EDGES=2048`)

- **Implementation (`qec_bd_wrapper`, `phase5_impl_util.rpt` & `phase5_impl_timing.rpt`):**
  - `CLB LUTs:` `49,803 / 274,080` (**18.17%**)
  - `CLB Registers:` `48,992 / 548,160` (**8.94%**)
  - `Block RAM Tile:` `2 / 912` (**0.22%**)
  - `Timing (100 MHz):` `WNS = 0.000 ns`, `TNS = 0.000 ns`, `0` failing endpoints
- **Live ZCU102 Decode Latency (`d=3, r=6, p=0.005, 1000 shots`):**
  - `mean = 4,770.0` cycles (`47.7 µs` at 100 MHz), `max = 8,236` cycles (`82.4 µs` at 100 MHz)

## 2. Cycle Profile & Limiting Resource

- **Where cycles go:** In `uf_core.v`, each `GROW/MERGE` iteration sweeps all `N` nodes and all `E` edges sequentially (`O(N + E)` per iteration). For `d = 3` (`N=48, E=174`), `INIT` + `PEEL` + `k` iterations takes ~`812` cycles (0 defects) to `4,770` cycles (mean).
- **Limiting resource:** **CLB LUTs** (because `uf_core.v` uses combinational reads on internal arrays, Vivado infers Distributed RAM + FFs rather than BRAM36).
- **Maximum supported `d` (current architecture):** **`d = 7`** (`672` nodes, `3,238` edges in a `2d=14` window, fitting in `MAX_NODES=1024, MAX_EDGES=4096` at ~36–40% LUTs). Scaling to `d = 11` (`2,640` nodes, `13,758` edges) requires converting `uf_core.v` arrays to synchronous 1-cycle-read BRAM36 (`52 / 912 = 5.7%` BRAM).

## 3. Phase 8 Optimisation: Clock Raise (`100 MHz -> 150 MHz`)

- Updated `vivado/constraints/zcu102_clk.xdc` to `create_clock -period 6.667 -name s_axi_aclk` (**150 MHz**, 1.5x speedup -> `mean = 31.8 µs`, `max = 54.9 µs` for `d = 3`).
- *(Synthesis & `xsim` regression results to be recorded below after Vivado run.)*
