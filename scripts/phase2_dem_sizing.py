#!/usr/bin/env python3
"""Phase 2: Extract real Stim DEM sizes for rotated surface code memory_z."""

import math
from collections import Counter
import stim


def analyze_dem(distance: int, rounds: int, p: float = 0.005):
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
    num_detectors = dem.num_detectors

    # Merge identical decomposed edge components (parallel mechanisms combined)
    edges = {}
    for instr in dem.flattened():
        if instr.type != "error":
            continue
        prob = instr.args_copy()[0]
        # Split decomposed hyperedges on '^'
        comp = []
        obs = 0
        for t in instr.targets_copy():
            if t.is_separator():
                if comp:
                    key = (tuple(sorted(comp)), obs)
                    edges[key] = edges.get(key, 0.0) + prob
                    comp = []
                    obs = 0
            elif t.is_relative_detector_id():
                comp.append(t.val)
            elif t.is_logical_observable_id():
                obs ^= (1 << t.val)
        if comp:
            key = (tuple(sorted(comp)), obs)
            edges[key] = edges.get(key, 0.0) + prob

    degree = Counter()
    boundary_edges = 0
    two_det_edges = 0
    weights = []
    for (nodes, _obs), prob in edges.items():
        prob_clamped = min(max(prob, 1e-9), 0.499999)
        w = math.log((1.0 - prob_clamped) / prob_clamped)
        weights.append(w)
        if len(nodes) == 1:
            boundary_edges += 1
            degree[nodes[0]] += 1
        elif len(nodes) == 2:
            two_det_edges += 1
            degree[nodes[0]] += 1
            degree[nodes[1]] += 1

    max_deg = max(degree.values()) if degree else 0
    return {
        "d": distance,
        "rounds": rounds,
        "detectors": num_detectors,
        "edges_total": len(edges),
        "edges_2det": two_det_edges,
        "edges_bnd": boundary_edges,
        "max_degree": max_deg,
        "min_w": min(weights) if weights else 0.0,
        "max_w": max(weights) if weights else 0.0,
    }


if __name__ == "__main__":
    print(f"{'d':>3} {'rounds':>6} {'detectors':>10} {'edges':>8} {'2-det':>8} {'bnd':>6} {'max_deg':>8} {'w_min':>8} {'w_max':>8}")
    for d in [3, 5, 7, 11]:
        info = analyze_dem(d, 2 * d)
        print(
            f"{info['d']:>3} {info['rounds']:>6} {info['detectors']:>10} "
            f"{info['edges_total']:>8} {info['edges_2det']:>8} {info['edges_bnd']:>6} "
            f"{info['max_degree']:>8} {info['min_w']:>8.2f} {info['max_w']:>8.2f}"
        )
