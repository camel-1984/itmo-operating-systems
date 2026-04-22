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


TOTAL_MEM_KIB = 8_106_124


def kib_to_gib(value_kib: float) -> float:
    return value_kib / 1024 / 1024


def main() -> None:
    output_dir = BASE_DIR / "plots"
    output_dir.mkdir(exist_ok=True)

    # Direct observations from the report.
    time_sec = [5, 15, 30, 55]
    mem_free_mib = [5737, 4208, 2032, 87]
    swap_free_mib = [3902, 3318, 3318, 2772]
    mem_pct = [7.4, 26.6, 53.8, 93.1]

    # VIRT is known exactly at 5 s, 15 s and from the OOM record.
    # The 30 s point is reconstructed schematically to keep the curve readable.
    virt_kib = [605_772, 2_165_220, 5_900_000, 11_004_336]

    # RES is known exactly at 5 s, approximately at 15 s and from the OOM record.
    # The 30 s point is reconstructed from %MEM and total RAM.
    res_kib = [
        599_376,
        int(2.1 * 1024 * 1024),
        int(TOTAL_MEM_KIB * 53.8 / 100),
        7_431_424,
    ]
    cpu_pct = [75, 100, 100, 92]

    # Schematic qualitative trend for the top list in top.
    prominence_index = [0.25, 0.55, 0.82, 1.0]
    stability_index = [0.95, 0.7, 0.45, 0.18]

    # Lower-bound estimate based on the last report.log record.
    final_array_size = 140_000_000
    array_size_million = [final_array_size * second / 55 / 1_000_000 for second in time_sec]

    plt.style.use("seaborn-v0_8-whitegrid")
    fig, axes = plt.subplots(2, 2, figsize=(13, 9))
    fig.suptitle(
        "Experiment 1, Stage 1: mem.bash memory behavior\n"
        "Measured points with schematic reconstruction for missing samples",
        fontsize=14,
    )

    ax = axes[0][0]
    ax.plot(time_sec, mem_free_mib, marker="o", linewidth=2.2, label="Free RAM, MiB")
    ax.plot(time_sec, swap_free_mib, marker="s", linewidth=2.2, label="Free swap, MiB")
    ax.set_title("System memory")
    ax.set_xlabel("Time, s")
    ax.set_ylabel("MiB")
    ax.legend()

    ax = axes[0][1]
    ax.plot(time_sec, [kib_to_gib(value) for value in virt_kib], marker="o", linewidth=2.2, label="VIRT, GiB")
    ax.plot(time_sec, [kib_to_gib(value) for value in res_kib], marker="s", linewidth=2.2, label="RES, GiB")
    ax.set_title("Process memory")
    ax.set_xlabel("Time, s")
    ax.set_ylabel("GiB")
    ax.legend()

    ax = axes[1][0]
    ax.plot(time_sec, cpu_pct, marker="o", linewidth=2.2, label="CPU, %")
    ax.plot(time_sec, mem_pct, marker="s", linewidth=2.2, label="MEM, %")
    ax.set_title("Process load")
    ax.set_xlabel("Time, s")
    ax.set_ylabel("%")
    ax.legend()

    ax = axes[1][1]
    ax.plot(time_sec, array_size_million, marker="o", linewidth=2.2, label="Array size, millions")
    ax.plot(time_sec, prominence_index, marker="s", linewidth=2.2, label="mem.bash prominence index")
    ax.plot(time_sec, stability_index, marker="^", linewidth=2.2, label="Other processes stability index")
    ax.axhline(final_array_size / 1_000_000, linestyle="--", linewidth=1.3, color="firebrick", label="Last report.log value")
    ax.set_title("Array growth and top-list dynamics")
    ax.set_xlabel("Time, s")
    ax.set_ylabel("Relative / millions")
    ax.legend()

    fig.tight_layout()

    png_path = output_dir / "experiment1_stage1_overview.png"
    pdf_path = output_dir / "experiment1_stage1_overview.pdf"
    fig.savefig(png_path, dpi=200, bbox_inches="tight")
    fig.savefig(pdf_path, bbox_inches="tight")


if __name__ == "__main__":
    main()
