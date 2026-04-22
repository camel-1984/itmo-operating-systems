#!/usr/bin/env python3

import os
from pathlib import Path


BASE_DIR = Path(__file__).resolve().parent
CACHE_DIR = BASE_DIR / ".plot_cache"
CACHE_DIR.mkdir(exist_ok=True)
MATPLOTLIB_CACHE_DIR = CACHE_DIR / "matplotlib"
FONTCONFIG_CACHE_DIR = CACHE_DIR / "fontconfig"
MATPLOTLIB_CACHE_DIR.mkdir(exist_ok=True)
FONTCONFIG_CACHE_DIR.mkdir(exist_ok=True)
os.environ.setdefault("MPLCONFIGDIR", str(MATPLOTLIB_CACHE_DIR))
os.environ.setdefault("XDG_CACHE_HOME", str(CACHE_DIR))

import matplotlib

matplotlib.use("Agg")

import matplotlib.pyplot as plt


def main() -> None:
    output_dir = BASE_DIR / "plots"
    output_dir.mkdir(exist_ok=True)

    # The report contains boundary values only, so the curves below are
    # intentionally schematic and interpolate the observed start/end states.
    time_sec = [0, 10, 20, 30, 40, 50, 60]
    mem_free_mib = [5146.8, 4520.0, 3550.0, 2550.0, 1500.0, 620.0, 108.5]
    swap_used_mib = [548.5, 720.0, 1100.0, 1750.0, 2450.0, 3100.0, 3493.3]

    mem1_res_gib = [0.53, 0.92, 1.55, 2.20, 2.85, 3.25, 3.50]
    mem2_res_gib = [0.53, 0.88, 1.48, 2.10, 2.72, 3.15, 3.45]

    mem1_pct = [6.9, 12.0, 20.1, 28.6, 37.0, 42.2, 45.0]
    mem2_pct = [6.9, 11.4, 19.2, 27.3, 35.3, 41.0, 44.3]

    kswapd_activity = [0.08, 0.15, 0.32, 0.55, 0.75, 0.90, 1.0]
    desktop_res_index = [1.0, 0.96, 0.90, 0.79, 0.66, 0.54, 0.42]

    plt.style.use("seaborn-v0_8-whitegrid")
    fig, axes = plt.subplots(2, 2, figsize=(13, 9))
    fig.suptitle(
        "Experiment 1, Stage 2: two concurrent memory consumers\n"
        "Schematic curves reconstructed from the report description",
        fontsize=14,
    )

    ax = axes[0][0]
    ax.plot(time_sec, mem_free_mib, marker="o", linewidth=2.2, label="Free RAM, MiB")
    ax.plot(time_sec, swap_used_mib, marker="s", linewidth=2.2, label="Used swap, MiB")
    ax.set_title("System memory")
    ax.set_xlabel("Time, s")
    ax.set_ylabel("MiB")
    ax.legend()

    ax = axes[0][1]
    ax.plot(time_sec, mem1_res_gib, marker="o", linewidth=2.2, label="mem.bash RES, GiB")
    ax.plot(time_sec, mem2_res_gib, marker="s", linewidth=2.2, label="mem2.bash RES, GiB")
    ax.set_title("Resident memory of both processes")
    ax.set_xlabel("Time, s")
    ax.set_ylabel("GiB")
    ax.legend()

    ax = axes[1][0]
    ax.plot(time_sec, mem1_pct, marker="o", linewidth=2.2, label="mem.bash %MEM")
    ax.plot(time_sec, mem2_pct, marker="s", linewidth=2.2, label="mem2.bash %MEM")
    ax.set_title("Share of RAM used by each process")
    ax.set_xlabel("Time, s")
    ax.set_ylabel("%")
    ax.legend()

    ax = axes[1][1]
    ax.plot(time_sec, kswapd_activity, marker="o", linewidth=2.2, label="kswapd0 activity index")
    ax.plot(time_sec, desktop_res_index, marker="s", linewidth=2.2, label="Desktop process RES index")
    ax.set_title("Qualitative dynamics in the top list")
    ax.set_xlabel("Time, s")
    ax.set_ylabel("Normalized index")
    ax.legend()

    fig.tight_layout()

    png_path = output_dir / "experiment1_stage2_overview.png"
    pdf_path = output_dir / "experiment1_stage2_overview.pdf"
    fig.savefig(png_path, dpi=200, bbox_inches="tight")
    fig.savefig(pdf_path, bbox_inches="tight")


if __name__ == "__main__":
    main()
