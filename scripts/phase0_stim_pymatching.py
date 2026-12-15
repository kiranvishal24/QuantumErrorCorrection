#!/usr/bin/env python3
"""Phase 0: Reproduce a Stim + PyMatching logical error rate curve for d = 3, 5, 7."""

import csv
import pathlib
import numpy as np
import stim
import pymatching
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt


def run_benchmark():
    distances = [3, 5, 7]
    phys_error_rates = [0.002, 0.004, 0.006, 0.008, 0.010, 0.012]
    num_shots = 20000
    seed_base = 20261215

    results = []
    for d in distances:
        rounds = d
        for p in phys_error_rates:
            circuit = stim.Circuit.generated(
                "surface_code:rotated_memory_z",
                rounds=rounds,
                distance=d,
                after_clifford_depolarization=p,
                after_reset_flip_probability=p,
                before_measure_flip_probability=p,
                before_round_data_depolarization=p,
            )
            dem = circuit.detector_error_model(decompose_errors=True)
            matcher = pymatching.Matching.from_detector_error_model(dem)
            sampler = circuit.compile_detector_sampler(seed=seed_base + d * 100 + int(p * 10000))
            syndromes, actual_obs = sampler.sample(shots=num_shots, separate_observables=True)
            predicted_obs = matcher.decode_batch(syndromes)
            num_errors = int(np.sum(np.any(predicted_obs != actual_obs, axis=1)))
            ler = num_errors / num_shots
            # 95% Wilson/normal approx standard error
            se = float(np.sqrt(ler * (1.0 - ler) / num_shots))
            results.append((d, rounds, p, num_shots, num_errors, ler, 1.96 * se))
            print(f"d={d} rounds={rounds} p={p:.4f} shots={num_shots} errors={num_errors} LER={ler:.5f} +/- {1.96*se:.5f}")

    docs_dir = pathlib.Path(__file__).resolve().parent.parent / "docs"
    docs_dir.mkdir(parents=True, exist_ok=True)

    csv_path = docs_dir / "phase0_ler_results.csv"
    with open(csv_path, "w", newline="") as f:
        writer = csv.writer(f)
        writer.writerow(["distance", "rounds", "physical_error_rate", "shots", "logical_errors", "logical_error_rate", "ci95"])
        writer.writerows(results)

    fig, ax = plt.subplots(figsize=(7.5, 5.0))
    for d in distances:
        pts = [r for r in results if r[0] == d]
        xs = [r[2] for r in pts]
        ys = [r[5] for r in pts]
        es = [r[6] for r in pts]
        ax.errorbar(xs, ys, yerr=es, marker="o", capsize=3, label=f"d = {d} (rounds = {d})")

    ax.set_yscale("log")
    ax.set_xlabel("Physical error rate p")
    ax.set_ylabel("Logical error rate (per shot)")
    ax.set_title("Phase 0: Stim + PyMatching Rotated Surface Code (Memory Z, 20k shots/pt)")
    ax.grid(True, which="both", linestyle="--", alpha=0.4)
    ax.legend()
    fig.tight_layout()
    plot_path = docs_dir / "phase0_ler_curve.png"
    fig.savefig(plot_path, dpi=150)
    print(f"Saved CSV to {csv_path}")
    print(f"Saved plot to {plot_path}")


if __name__ == "__main__":
    run_benchmark()
