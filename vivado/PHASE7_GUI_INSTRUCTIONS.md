# Phase 7 — Vivado 2024.2 GUI Instructions (`tb_uf_correlated.v` in `xsim`)

**No Tcl scripts or batch flows are used. Use the existing `qec_uf_zcu102` project.**

1. Open `qec_uf_zcu102.xpr` in **Vivado 2024.2**.
2. **Add Simulation Sources** (uncheck *Copy sources into project*):
   - `tb/tb_uf_correlated.v` -> right-click -> **Set as Top**.
3. **Run Simulation -> Run Behavioral Simulation**, click **Run All** (`F3`).
4. Verify the **Tcl Console** prints:
   ```
   Phase 7 Correlated Summary: plain=1(...) weighted=1(...) corr=0(...) failures=0
   ```
   and paste that summary line back in chat!
