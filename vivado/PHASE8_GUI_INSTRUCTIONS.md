# Phase 8 — Vivado 2024.2 GUI Instructions (150 MHz Synthesis + Regression)

1. Open `qec_uf_zcu102.xpr` in **Vivado 2024.2**.
2. **Regression check:** Set `tb_uf_correlated` (or `tb_uf_core_weighted`) as Simulation Top -> **Run Behavioral Simulation -> Run All** (`F3`) -> confirm `failures=0`.
3. **150 MHz Synthesis:** Set `uf_top` as Design Sources Top -> **Run Synthesis** -> **Open Synthesized Design** -> **Report Utilization** and **Report Timing Summary**.
4. Share the `150 MHz` `WNS` / `TNS` and Utilization numbers here!
