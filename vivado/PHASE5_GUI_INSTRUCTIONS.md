# Phase 5 — Vivado 2024.2 GUI Instructions (Zynq PS + AXI DMA Block Design & Bitstream)

**No Tcl scripts or batch flows are used. Use the existing `qec_uf_zcu102` project.**

## 1. Simulate `uf_pl_top` in `xsim` First
1. Open `qec_uf_zcu102.xpr` in **Vivado 2024.2**.
2. **Add Design Sources** (uncheck *Copy sources into project*):
   - `rtl/uf_axis_bridge.v`
   - `rtl/uf_pl_top.v`
3. **Add Simulation Sources** (uncheck *Copy sources into project*):
   - `tb/tb_uf_pl_top.v` -> right-click -> **Set as Top**.
4. **Run Simulation -> Run Behavioral Simulation**, click **Run All** (`F3`) -> verify:
   ```
   Phase 5 PL Top Summary: 50 tests, 0 failures
   ```

## 2. Create the ZCU102 Block Design (GUI)
1. In **Flow Navigator**, click **IP Integrator -> Create Block Design** -> name it `qec_bd` -> **OK**.
2. Click **+** (**Add IP**), add **Zynq UltraScale+ MPSoC**, then click **Run Block Automation** (apply ZCU102 preset) -> **OK**.
3. Double-click the Zynq MPSoC block -> **PS-PL Configuration -> PS-PL Interfaces -> Slave Interface -> AXI HP -> AXI HP0 FPD** (enable **64-bit** or **32-bit**). Also verify **AXI HPM0 FPD** is enabled under Master Interface -> **OK**.
4. Click **+** (**Add IP**), add **AXI Direct Memory Access** (`axi_dma_0`):
   - Double-click `axi_dma_0`:
     - Uncheck **Enable Scatter Gather Engine** (Simple DMA mode).
     - Set **Width of Buffer Length Register** = `16`.
     - Stream Data Width = `32` for both MM2S and S2MM -> **OK**.
5. Right-click empty canvas -> **Add Module...** -> select **`uf_pl_top`** -> **OK**.
6. Click **Run Connection Automation** (check All Automation):
   - `uf_pl_top_0/s_axi_*` -> `zynq_ultra_ps_e_0/M_AXI_HPM0_FPD`
   - `axi_dma_0/S_AXI_LITE` -> `zynq_ultra_ps_e_0/M_AXI_HPM0_FPD`
   - `axi_dma_0/M_AXI_MM2S` & `M_AXI_S2MM` -> `zynq_ultra_ps_e_0/S_AXI_HP0_FPD`
7. Manually wire the two AXI4-Stream ports on the canvas:
   - `axi_dma_0/M_AXIS_MM2S` -> `uf_pl_top_0/s_axis`
   - `uf_pl_top_0/m_axis` -> `axi_dma_0/S_AXIS_S2MM`
8. Open the **Address Editor** tab and note the base addresses assigned to `uf_pl_top_0` (e.g. `0xA0000000`) and `axi_dma_0` (e.g. `0xA0010000`).
9. Press `F6` (**Validate Design**) -> confirm 0 errors.

## 3. Generate Bitstream & Export Hardware
1. In **Sources -> Design Sources**, right-click `qec_bd.bd` -> **Create HDL Wrapper** (*Let Vivado manage wrapper and auto-update*) -> **OK**.
2. Right-click `qec_bd_wrapper` -> **Set as Top**.
3. Click **Flow Navigator -> Program and Debug -> Generate Bitstream** -> **OK**.
4. After bitstream completes, copy the `.bit` file into `vivado/bitstreams/qec_phase5.bit`, and click **File -> Export -> Export Hardware** (*Include bitstream*) to `vivado/bitstreams/qec_phase5.xsa`.
5. Share the `xsim` summary, Address Editor base addresses, and Implementation utilization/timing summary here!
