# Phase 3 — Vivado 2024.2 GUI Instructions (`uf_core.v` + `xsim` + Synthesis)

**No Tcl scripts or batch flows are used. All sources are pure Verilog (`.v` / `.vh`).**

## 1. Create the Vivado Project (First Time Only)
1. Launch **Vivado 2024.2** and click **Create Project**.
2. Click **Next**, set:
   - **Project name:** `qec_uf_zcu102`
   - **Project location:** `/home/magiclab/kiran/qec/QuantumErrorCorrection/vivado`
   - Check **Create project subdirectory** (generated files stay inside `vivado/qec_uf_zcu102/` and are ignored by `.gitignore`).
3. Select **RTL Project** and check **Do not specify sources at this time** -> **Next**.
4. Under **Default Part**, switch to **Boards**, search for **ZCU102** (`Zynq UltraScale+ ZCU102 Evaluation Board`), select it -> **Next** -> **Finish**.

## 2. Add Verilog Design and Simulation Sources
1. In the **Sources** pane, click **+** (**Add Sources**):
   - Select **Add or create design sources** -> **Next** -> **Add Files**.
   - Select `rtl/qec_uf_defs.vh` and `rtl/uf_core.v`.
   - Uncheck **Copy sources into project** -> **Finish**.
2. Click **+** (**Add Sources**) again:
   - Select **Add or create simulation sources** -> **Next** -> **Add Files**.
   - Select `tb/tb_uf_core_plain.v`.
   - Uncheck **Copy sources into project** -> **Finish**.
3. In **Sources -> Simulation Sources**, right-click `tb_uf_core_plain.v` and select **Set as Top**.
4. In **Sources -> Design Sources**, verify `uf_core.v` is **Top** for synthesis.

## 3. Run Behavioral Simulation in `xsim`
1. In the left **Flow Navigator**, click **Simulation -> Run Simulation -> Run Behavioral Simulation**.
2. Once `xsim` opens, click **Run All** (`F3`) so the simulation runs to `$finish`.
3. Check the **Tcl Console** output at the bottom for:
   ```
   Phase 3 Plain UF Summary: 2009 tests, 0 failures
   ```
4. Paste that summary line (or any errors) back in chat.

## 4. Run Synthesis (Phase 3 Exit Gate)
1. In **Flow Navigator**, click **Synthesis -> Run Synthesis** -> **OK**.
2. After synthesis finishes, click **Open Synthesized Design**.
3. Click **Reports -> Report Utilization** -> **OK**, and **Reports -> Report Timing Summary** -> **OK**.
4. Save/export both reports to `vivado/reports/phase3_synth_util.txt` and `vivado/reports/phase3_synth_timing.txt` (or paste the Utilization + WNS/TNS summary in chat).
