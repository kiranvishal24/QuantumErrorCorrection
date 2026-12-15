# Phase 3 — Vivado 2024.2 GUI Instructions (`uf_core` v1 + `xsim` + Synthesis)

**No Tcl scripts or batch flows are used.** Follow these steps in the **Vivado 2024.2 GUI**:

## 1. Create the Vivado Project (First Time Only)
1. Launch **Vivado 2024.2** and click **Create Project**.
2. Click **Next**, set:
   - **Project name:** `qec_uf_zcu102`
   - **Project location:** `/home/magiclab/kiran/qec/QuantumErrorCorrection/vivado`
   - Check **Create project subdirectory** (so generated files live in `vivado/qec_uf_zcu102/` and are ignored by `.gitignore`).
3. Select **RTL Project** and check **Do not specify sources at this time** -> **Next**.
4. Under **Default Part**, switch to **Boards**, search for **ZCU102** (`Zynq UltraScale+ ZCU102 Evaluation Board`), select it -> **Next** -> **Finish**.

## 2. Add RTL and Testbench Sources
1. In the **Sources** pane, click **+** (**Add Sources**):
   - Select **Add or create design sources** -> **Next** -> **Add Files**.
   - Select `rtl/qec_uf_defs.vh` and `rtl/uf_core.sv`.
   - Uncheck **Copy sources into project** (keep them linked in `rtl/` so git tracks them directly) -> **Finish**.
2. Click **+** (**Add Sources**) again:
   - Select **Add or create simulation sources** -> **Next** -> **Add Files**.
   - Select `tb/tb_uf_core_plain.sv`.
   - Uncheck **Copy sources into project** -> **Finish**.
3. In **Sources -> Simulation Sources**, right-click `tb_uf_core_plain.sv` and select **Set as Top**.
4. In **Sources -> Design Sources**, verify `uf_core.sv` is **Top** for synthesis.

## 3. Run Behavioral Simulation in `xsim`
1. In the left **Flow Navigator**, click **Simulation -> Run Simulation -> Run Behavioral Simulation**.
2. Wait for `xsim` to compile and launch.
3. In the simulation toolbar (or Tcl Console input bar at the bottom of the GUI), click **Run All** (F3) so the simulation runs to `$finish`.
4. Check the **Tcl Console** output at the bottom for:
   ```
   Phase 3 Plain UF Summary: 2009 tests, 0 failures
   ```
5. Copy/paste that summary line (or any error messages) back to the agent.

## 4. Run Synthesis (Phase 3 Exit Gate)
1. In the left **Flow Navigator**, click **Synthesis -> Run Synthesis** -> **OK**.
2. After synthesis completes, click **Open Synthesized Design**.
3. Click **Reports -> Report Utilization** -> **OK**, and **Reports -> Report Timing Summary** -> **OK**.
4. Save/export both reports (or paste the **Slice Logic / Block RAM** utilization table and **WNS / TNS** timing summary) to `vivado/reports/phase3_synth_util.txt` and `vivado/reports/phase3_synth_timing.txt` (or paste them in chat) so we can log them for the Phase 3 exit gate.
