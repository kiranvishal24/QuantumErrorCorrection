#!/usr/bin/env python3
"""Phase 4: Convert Stim circuit-level DEM into hardware node/edge/adj tables
and syndrome test vectors (.hex) for Vivado xsim (tb_uf_core_weighted.v).
"""

import math
import pathlib
import numpy as np
import stim


def build_tables_and_vectors(distance: int, rounds: int, p: float, num_shots: int, out_dir: pathlib.Path, seed: int):
    circuit = stim.Circuit.generated(
        "surface_code:rotated_memory_z",
        rounds=rounds,
        distance=distance,
        after_clifford_depolarization=p,
        after_reset_flip_probability=p,
        before_measure_flip_probability=p,
        before_round_data_depolarization=p,
    )
    dem = circuit.detector_error_model(decompose_errors=True)
    num_nodes = dem.num_detectors

    # Merge parallel decomposed 1-det and 2-det components
    # Key: (sorted_nodes_tuple, obs_mask) -> combined probability (XOR approx for small p)
    merged = {}
    for instr in dem.flattened():
        if instr.type != "error":
            continue
        prob = instr.args_copy()[0]
        comp = []
        obs = 0
        for t in instr.targets_copy():
            if t.is_separator():
                if comp:
                    key = (tuple(sorted(comp)), obs)
                    p_old = merged.get(key, 0.0)
                    merged[key] = p_old * (1.0 - prob) + prob * (1.0 - p_old)
                    comp = []
                    obs = 0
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
        if len(nodes) == 0 or len(nodes) > 2:
            continue
        p_clamped = min(max(prob, 1e-9), 0.499999)
        w_float = math.log((1.0 - p_clamped) / p_clamped)
        w_int = max(1, min(63, int(round(w_float * 4.0))))
        na = nodes[0]
        nb = nodes[1] if len(nodes) == 2 else 0xFFF
        eid = len(edges)
        edges.append((na, nb, w_int, obs & 1))
        adj[na].append(eid)
        if nb != 0xFFF:
            adj[nb].append(eid)

    # Sample circuit-level syndromes from Stim
    sampler = circuit.compile_detector_sampler(seed=seed)
    syndromes, actual_obs = sampler.sample(shots=num_shots, separate_observables=True)

    out_dir.mkdir(parents=True, exist_ok=True)
    prefix = f"d{distance}_r{rounds}"

    # Write node table hex: {in_commit[0], degree[4:0], adj_off[14:0]}
    with open(out_dir / f"{prefix}_nodes.hex", "w") as f:
        off = 0
        for nid in range(num_nodes):
            deg = len(adj[nid])
            assert deg < 32, f"Degree {deg} exceeds 5-bit field"
            word = (1 << 20) | (deg << 15) | off
            f.write(f"{word:08x}\n")
            off += deg

    # Write edge table hex: {in_commit[0], obs[0], weight[5:0], node_b[11:0], node_a[11:0]}
    with open(out_dir / f"{prefix}_edges.hex", "w") as f:
        for na, nb, w_int, obs in edges:
            word = (1 << 31) | (obs << 30) | (w_int << 24) | (nb << 12) | na
            f.write(f"{word:08x}\n")

    # Write adj table hex: edge_id
    adj_flat = [eid for lst in adj for eid in lst]
    with open(out_dir / f"{prefix}_adj.hex", "w") as f:
        for eid in adj_flat:
            f.write(f"{eid:04x}\n")

    # Write syndrome shots hex: 256-bit (64 hex chars) per shot (supports up to 256 nodes)
    with open(out_dir / f"{prefix}_syndromes.hex", "w") as f:
        for s in range(num_shots):
            val = 0
            for nid in range(num_nodes):
                if syndromes[s, nid]:
                    val |= (1 << nid)
            f.write(f"{val:064x}\n")

    print(
        f"[{prefix}] nodes={num_nodes}, edges={len(edges)}, adj={len(adj_flat)}, "
        f"shots={num_shots}, weights=[{min(e[2] for e in edges)}, {max(e[2] for e in edges)}]"
    )


if __name__ == "__main__":
    vec_dir = pathlib.Path(__file__).resolve().parent.parent / "tb" / "vectors"
    build_tables_and_vectors(distance=3, rounds=6, p=0.005, num_shots=100, out_dir=vec_dir, seed=4003)
    build_tables_and_vectors(distance=5, rounds=10, p=0.005, num_shots=100, out_dir=vec_dir, seed=4005)
