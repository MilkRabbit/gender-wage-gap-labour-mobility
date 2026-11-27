from pathlib import Path
import sys

import matplotlib.pyplot as plt
from matplotlib.ticker import MaxNLocator
import pandas as pd


folder = Path(__file__).resolve().parent
draws = pd.read_csv(folder / "5.permutation draws.csv").drop_duplicates()
if draws.duplicated(["draw", "sample"]).any():
    raise ValueError("The same draw and sample have different results.")

# Baseline probit coefficients for the pooled sample, women and men.
samples = ["overall", "female", "male"]
titles = ["Pooled", "Women", "Men"]
baseline = [-0.74325077, -0.56486467, -0.91589896]

plt.rcParams.update({
    "font.family": "sans-serif",
    "font.sans-serif": ["Arial", "DejaVu Sans"],
    "pdf.fonttype": 42,
    "axes.linewidth": 0.8,
    "xtick.major.width": 0.8,
    "ytick.major.width": 0.8,
    "xtick.major.size": 3,
    "ytick.major.size": 3,
})

width = 17.595 / 2.54  # Convert the figure width from cm to inches.
fig, axes = plt.subplots(1, 3, figsize=(width, width * 0.335))
fig.subplots_adjust(left=0.062, right=0.995, bottom=0.175, top=0.855, wspace=0.20)

for i in range(3):
    ax = axes[i]
    sample_draws = draws[draws["sample"] == samples[i]]
    if set(sample_draws["draw"]) != set(range(1, 1001)) or sample_draws["coef"].isna().any():
        raise ValueError(f"Expected 1,000 valid draws for {titles[i]}.")

    counts, _, _ = ax.hist(
        sample_draws["coef"], bins=40, color="#9ecae1",
        edgecolor="white", linewidth=0.4,
    )
    ax.set_ylim(0, counts.max() * 1.16)
    ax.axvline(0, ymax=0.85, color="#7f7f7f", linewidth=0.8, linestyle=(0, (2, 2)), zorder=1)
    ax.axvline(
        baseline[i], ymax=0.85, color="#c0392b", linewidth=1.4, zorder=3,
        label=f"Baseline = {baseline[i]:.3f}",
    )

    ax.set_title(titles[i], fontsize=10, pad=4)
    ax.set_xlabel("Placebo coefficient", fontsize=10, labelpad=2)
    if i == 0:
        ax.set_ylabel("Frequency", fontsize=10, labelpad=3)
    ax.tick_params(labelsize=9, pad=2)
    ax.xaxis.set_major_locator(MaxNLocator(nbins=5))
    ax.yaxis.set_major_locator(MaxNLocator(nbins=5, integer=True))
    ax.legend(
        loc="upper left", fontsize=9, frameon=False, handlelength=1.1,
        borderaxespad=0.2, handletextpad=0.5,
    )

# Save beside the script unless an output path is given.
output = folder / "Figure_1.pdf"
if len(sys.argv) > 1:
    output = Path(sys.argv[1])
fig.savefig(output, facecolor="white")
