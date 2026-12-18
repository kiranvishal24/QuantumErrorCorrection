#!/usr/bin/env python3
"""Phase 5: PS-side (ZCU102 Ubuntu ARM) closed-loop QEC runner.

1. Builds a Stim circuit + DEM for (d, rounds, p)
2. Converts DEM to node/edge/adj tables and loads them into PL via AXI4-Lite (/dev/mem)
3. Samples shots with Stim, streams syndrome packets via u-dma-buf + AXI DMA (or AXI4-Lite
   fallback), receives result packets, and compares LER against PyMatching.

Enforces all 5 ZCU102 & u-dma-buf hardware safety rules (.agents/rules.md).
"""

import argparse
import math
import mmap
import os
import pathlib
import struct
import time
import numpy as np
import stim
import pymatching

# Register offsets matching ps/qec_uf_defs.h
REG_CTRL              = 0x000
REG_STATUS            = 0x004
REG_DISTANCE          = 0x008
REG_NUM_NODES         = 0x00C
REG_NUM_EDGES         = 0x010
REG_MODE              = 0x020
REG_GRAPH_LOAD_ADDR   = 0x028
REG_GRAPH_LOAD_DATA0  = 0x02C
REG_GRAPH_LOAD_DATA1  = 0x030
REG_DEFECT_ADDR       = 0x034
REG_DEFECT_DATA       = 0x038
REG_CNT_DECODE_CYCLES = 0x040
REG_CNT_WIN_COUNT     = 0x050
REG_LAST_RESULT       = 0x060

# AXI DMA Simple Mode offsets
DMA_MM2S_DMACR        = 0x00
DMA_MM2S_DMASR        = 0x04
DMA_MM2S_SA           = 0x18
DMA_MM2S_LENGTH       = 0x28
DMA_S2MM_DMACR        = 0x30
DMA_S2MM_DMASR        = 0x34
DMA_S2MM_DA           = 0x48
DMA_S2MM_LENGTH       = 0x58

POLL_SLEEP_S          = 0.0001
POLL_MAX_ITERS        = 20000  # 2.0s timeout at 100 us/iter


class MmapReg:
    def __init__(self, base_addr: int, size: int = 0x10000):
        self.fd = os.open("/dev/mem", os.O_RDWR | os.O_SYNC)
        self.mem = mmap.mmap(
            self.fd, size, mmap.MAP_SHARED,
            mmap.PROT_READ | mmap.PROT_WRITE, offset=base_addr,
        )

    def read32(self, off: int) -> int:
        return struct.unpack("<I", self.mem[off:off + 4])[0]

    def write32(self, off: int, val: int):
        self.mem[off:off + 4] = struct.pack("<I", val & 0xFFFFFFFF)

    def close(self):
        self.mem.close()
        os.close(self.fd)


class Udmabuf:
    """Safe u-dma-buf wrapper: O_SYNC, dynamic phys_addr/size, strict bounds."""

    def __init__(self, name: str = "udmabuf0"):
        sys_candidates = [
            pathlib.Path(f"/sys/class/u-dma-buf/{name}"),
            pathlib.Path(f"/sys/class/udmabuf/{name}"),
        ]
        sys_dir = next((p for p in sys_candidates if p.exists()), None)
        if sys_dir is None:
            raise FileNotFoundError(f"sysfs entry not found for {name}")

        self.phys_addr = int((sys_dir / "phys_addr").read_text().strip(), 0)
        self.size = int((sys_dir / "size").read_text().strip(), 0)
        self.fd = os.open(f"/dev/{name}", os.O_RDWR | os.O_SYNC)
        self.mem = mmap.mmap(
            self.fd, self.size, mmap.MAP_SHARED,
            mmap.PROT_READ | mmap.PROT_WRITE, offset=0,
        )

    def check_bounds(self, offset: int, transfer_bytes: int):
        if offset < 0 or transfer_bytes < 0 or (offset + transfer_bytes) > self.size:
            raise ValueError(
                f"DMA bounds violation: offset={offset} + bytes={transfer_bytes} > size={self.size}"
            )

    def write32(self, off: int, val: int):
        self.check_bounds(off, 4)
        self.mem[off:off + 4] = struct.pack("<I", val & 0xFFFFFFFF)

    def read32(self, off: int) -> int:
        self.check_bounds(off, 4)
        return struct.unpack("<I", self.mem[off:off + 4])[0]

    def close(self):
        self.mem.close()
        os.close(self.fd)


def poll_until(read_fn, mask: int, label: str, max_iters: int = POLL_MAX_ITERS):
    for _ in range(max_iters):
        if (read_fn() & mask) != 0:
            return
        time.sleep(POLL_SLEEP_S)
    raise TimeoutError(f"Hardware polling timeout waiting for {label} (mask=0x{mask:x})")


def check_fpga_loaded():
    state_path = pathlib.Path("/sys/class/fpga_manager/fpga0/state")
    if state_path.exists():
        state = state_path.read_text().strip()
        if state != "operating":
            raise RuntimeError(
                f"FPGA not in 'operating' state (got '{state}'). Load bitstream via fpgautil first."
            )


def dem_to_tables(dem: stim.DetectorErrorModel):
    num_nodes = dem.num_detectors
    merged = {}
    for instr in dem.flattened():
        if instr.type != "error":
            continue
        prob = instr.args_copy()[0]
        comp, obs = [], 0
        for t in instr.targets_copy():
            if t.is_separator():
                if comp:
                    key = (tuple(sorted(comp)), obs)
                    p_old = merged.get(key, 0.0)
                    merged[key] = p_old * (1.0 - prob) + prob * (1.0 - p_old)
                    comp, obs = [], 0
            elif t.is_relative_detector_id():
                comp.append(t.val)
            elif t.is_logical_observable_id():
                obs ^= (1 << t.val)
        if comp:
            key = (tuple(sorted(comp)), obs)
            p_old = merged.get(key, 0.0)
            merged[key] = p_old * (1.0 - prob) + prob * (1.0 - p_old)

    edges = []
    adj = [[] for _ in range(num_nodes)]
    for (nodes, obs), prob in sorted(merged.items()):
        if not (1 <= len(nodes) <= 2):
            continue
        p_c = min(max(prob, 1e-9), 0.499999)
        w_int = max(1, min(63, int(round(4.0 * math.log((1.0 - p_c) / p_c)))))
        na = nodes[0]
        nb = nodes[1] if len(nodes) == 2 else 0xFFF
        eid = len(edges)
        edges.append((na, nb, w_int, obs & 1))
        adj[na].append(eid)
        if nb != 0xFFF:
            adj[nb].append(eid)

    node_words = []
    off = 0
    for lst in adj:
        node_words.append((1 << 20) | (len(lst) << 15) | off)
        off += len(lst)
    edge_words = [((1 << 31) | (obs << 30) | (w << 24) | (nb << 12) | na) for na, nb, w, obs in edges]
    adj_words = [eid for lst in adj for eid in lst]
    return num_nodes, len(edges), node_words, edge_words, adj_words


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--distance", type=int, default=3)
    ap.add_argument("--rounds", type=int, default=6)
    ap.add_argument("--p", type=float, default=0.005)
    ap.add_argument("--shots", type=int, default=1000)
    ap.add_argument("--mode", type=int, default=1, help="0=plain, 1=weighted")
    ap.add_argument("--ctrl-base", type=lambda x: int(x, 0), default=0xA0010000)
    ap.add_argument("--dma-base", type=lambda x: int(x, 0), default=0xA0000000)
    ap.add_argument("--udmabuf", type=str, default="udmabuf0")
    ap.add_argument("--axi-lite", action="store_true", help="Use AXI4-Lite defect loading")
    ap.add_argument("--dry-run", action="store_true", help="Run Stim + PyMatching only (no /dev/mem)")
    args = ap.parse_args()

    circuit = stim.Circuit.generated(
        "surface_code:rotated_memory_z",
        rounds=args.rounds,
        distance=args.distance,
        after_clifford_depolarization=args.p,
        after_reset_flip_probability=args.p,
        before_measure_flip_probability=args.p,
        before_round_data_depolarization=args.p,
    )
    dem = circuit.detector_error_model(decompose_errors=True)
    num_nodes, num_edges, node_w, edge_w, adj_w = dem_to_tables(dem)
    print(f"DEM prepared: d={args.distance} rounds={args.rounds} nodes={num_nodes} edges={num_edges} adj={len(adj_w)}")

    sampler = circuit.compile_detector_sampler(seed=5000 + args.distance)
    syndromes, actual_obs = sampler.sample(shots=args.shots, separate_observables=True)

    matcher = pymatching.Matching.from_detector_error_model(dem)
    pm_pred = matcher.decode_batch(syndromes)
    pm_errs = int(np.sum(np.any(pm_pred != actual_obs, axis=1)))
    print(f"PyMatching baseline: {pm_errs}/{args.shots} errors (LER = {pm_errs/args.shots:.5f})")

    if args.dry_run:
        print("Dry-run complete (skipped hardware access).")
        return

    check_fpga_loaded()

    ctrl = MmapReg(args.ctrl_base)
    use_axi_lite = args.axi_lite
    dma = None
    buf = None

    try:
        if not use_axi_lite:
            try:
                dma = MmapReg(args.dma_base)
                buf = Udmabuf(args.udmabuf)
            except (FileNotFoundError, PermissionError) as exc:
                print(f"Note: {exc}; falling back to AXI4-Lite mode.")
                use_axi_lite = True

        ctrl.write32(REG_MODE, args.mode)
        ctrl.write32(REG_DISTANCE, args.distance)
        ctrl.write32(REG_NUM_NODES, num_nodes)
        ctrl.write32(REG_NUM_EDGES, num_edges)

        for idx, w in enumerate(node_w):
            ctrl.write32(REG_GRAPH_LOAD_ADDR, (idx << 2) | 0)
            ctrl.write32(REG_GRAPH_LOAD_DATA0, w)
            ctrl.write32(REG_GRAPH_LOAD_DATA1, 0)
        for idx, w in enumerate(edge_w):
            ctrl.write32(REG_GRAPH_LOAD_ADDR, (idx << 2) | 1)
            ctrl.write32(REG_GRAPH_LOAD_DATA0, w)
            ctrl.write32(REG_GRAPH_LOAD_DATA1, 0)
        for idx, w in enumerate(adj_w):
            ctrl.write32(REG_GRAPH_LOAD_ADDR, (idx << 2) | 2)
            ctrl.write32(REG_GRAPH_LOAD_DATA0, w)
            ctrl.write32(REG_GRAPH_LOAD_DATA1, 0)

        hw_errs = 0
        cycles_list = []
        t0 = time.time()

        if use_axi_lite:
            for s in range(args.shots):
                for nid in range(num_nodes):
                    ctrl.write32(REG_DEFECT_ADDR, nid)
                    ctrl.write32(REG_DEFECT_DATA, 1 if syndromes[s, nid] else 0)
                ctrl.write32(REG_CTRL, 0x1)
                poll_until(lambda: ctrl.read32(REG_STATUS), 0x2, "REG_STATUS.done")
                pred_obs = ctrl.read32(REG_LAST_RESULT) & 1
                cycles_list.append(ctrl.read32(REG_CNT_DECODE_CYCLES))
                if pred_obs != int(actual_obs[s, 0]):
                    hw_errs += 1
        else:
            dma.write32(DMA_MM2S_DMACR, 0x04)
            dma.write32(DMA_S2MM_DMACR, 0x04)
            dma.write32(DMA_MM2S_DMACR, 0x01)
            dma.write32(DMA_S2MM_DMACR, 0x01)

            payload_words = (num_nodes + 31) // 32
            tx_bytes = 4 * (1 + payload_words)
            rx_bytes = 16
            tx_off = 0x0000
            rx_off = 0x1000
            buf.check_bounds(tx_off, tx_bytes)
            buf.check_bounds(rx_off, rx_bytes)

            for s in range(args.shots):
                hdr = ((payload_words & 0x7F) << 25) | (1 << 24) | (s & 0xFFFF)
                buf.write32(tx_off, hdr)
                for w_idx in range(payload_words):
                    word = 0
                    for b in range(32):
                        nid = w_idx * 32 + b
                        if nid < num_nodes and syndromes[s, nid]:
                            word |= (1 << b)
                    buf.write32(tx_off + 4 * (1 + w_idx), word)

                dma.write32(DMA_S2MM_DA, buf.phys_addr + rx_off)
                dma.write32(DMA_S2MM_LENGTH, rx_bytes)
                dma.write32(DMA_MM2S_SA, buf.phys_addr + tx_off)
                dma.write32(DMA_MM2S_LENGTH, tx_bytes)

                poll_until(lambda: dma.read32(DMA_S2MM_DMASR), 0x02, "DMA_S2MM_DMASR.IOC")

                res_w1 = buf.read32(rx_off + 4)
                res_w2 = buf.read32(rx_off + 8)
                pred_obs = res_w1 & 1
                cycles_list.append(res_w2)
                if pred_obs != int(actual_obs[s, 0]):
                    hw_errs += 1

        dt = time.time() - t0
        print(f"Hardware ZCU102 UF:  {hw_errs}/{args.shots} errors (LER = {hw_errs/args.shots:.5f}) in {dt:.2f}s")
        print(f"Decode cycles: mean={np.mean(cycles_list):.1f}, max={np.max(cycles_list)}")
    finally:
        if dma is not None:
            dma.write32(DMA_MM2S_DMACR, 0x00)
            dma.write32(DMA_S2MM_DMACR, 0x00)
            dma.close()
        if buf is not None:
            buf.close()
        ctrl.close()


if __name__ == "__main__":
    main()
