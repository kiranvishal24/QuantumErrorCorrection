# Phase 6 — Vivado 2024.2 GUI Instructions (`tb_window_stream.v` in `xsim`)

**No Tcl scripts or batch flows are used. Use the existing `qec_uf_zcu102` project.**

1. Open `qec_uf_zcu102.xpr` in **Vivado 2024.2**.
2. **Add Design Sources** (uncheck *Copy sources into project*):
   - `rtl/round_injector.v`
   - `rtl/window_controller.v`
   - `rtl/perf_counters.v`
3. **Add Simulation Sources** (uncheck *Copy sources into project*):
   - `tb/tb_window_stream.v` -> right-click -> **Set as Top**.
4. **Run Simulation -> Run Behavioral Simulation**, click **Run All** (`F3`).
5. Verify the **Tcl Console** prints:
   ```
   Phase 6 Streaming Summary: wins=... max_q=... misses=... failures=0
   ```
   and paste that summary line back in chat!
