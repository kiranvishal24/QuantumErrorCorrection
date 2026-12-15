# Phase 4 — Vivado 2024.2 GUI Instructions (`uf_top.v` + Weighted `xsim` + Synthesis + Timing)

**No Tcl scripts or batch flows are used. Use the existing `qec_uf_zcu102` project.**

## 1. Add Phase 4 Sources to `qec_uf_zcu102`
1. Open `/home/magiclab/kiran/qec/QuantumErrorCorrection/vivado/qec_uf_zcu102/qec_uf_zcu102.xpr` in **Vivado 2024.2**.
2. **Add Design Sources** (**+** -> *Add or create design sources*, uncheck *Copy sources into project*):
   - `rtl/uf_axi_ctrl.v`
   - `rtl/uf_top.v`
3. Under **Sources -> Design Sources**, right-click `uf_top.v` -> **Set as Top**.
4. **Add Constraints** (**+** -> *Add or create constraints*, uncheck *Copy constraints into project*):
   - `vivado/constraints/zcu102_clk.xdc`
5. **Add Simulation Sources** (**+** -> *Add or create simulation sources*, uncheck *Copy sources into project*):
   - `tb/tb_uf_core_weighted.v`
6. Under **Sources -> Simulation Sources**, right-click `tb_uf_core_weighted.v` -> **Set as Top**.

## 2. Run Behavioral Simulation in `xsim`
1. In **Flow Navigator**, click **Simulation -> Run Simulation -> Run Behavioral Simulation**.
2. Click **Run All** (`F3`).
3. Verify the **Tcl Console** prints:
   ```
   Phase 4 Weighted UF Summary: 202 tests, 0 failures
   ```
4. Paste that summary line back in chat.

## 3. Run Synthesis & Timing Summary (Phase 4 Exit Gate)
1. In **Flow Navigator**, click **Synthesis -> Run Synthesis** -> **OK**.
2. After synthesis completes, click **Open Synthesized Design**.
3. Click **Reports -> Report Utilization** -> **OK**, and **Reports -> Report Timing Summary** -> **OK**.
4. Share the **Utilization** and **WNS / TNS** (100 MHz `s_axi_aclk`) numbers in chat (or save them to `vivado/reports/phase4_synth_util.rpt` and `vivado/reports/phase4_synth_timing.rpt`).
