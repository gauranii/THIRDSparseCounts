# -----------------------------------------------------------------------------
# File:    python/riskdiff/plots.py
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328.
#          Figures 1 to 3.
# Purpose: The size figures: empirical size of the eight tests against C
#          (n2 = C n1), one panel per pi setting (columns) and k (rows).
# Inputs:  None.
# Outputs: None.
# Usage:   from riskdiff.plots import size_figure, size_plot_data
#          size_figure(size_plot_data(rates), "figure.pdf")
# Source:  R/plots.R.
# -----------------------------------------------------------------------------
import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt  # noqa: E402
import pandas as pd  # noqa: E402
from matplotlib.patches import Rectangle  # noqa: E402

from .designs import PI_SETTINGS  # noqa: E402
from .setup import PAPER  # noqa: E402

# The tests in the order of the legend, with colour, line type and symbol.
TEST_STYLES = pd.DataFrame({
    "test": ["Tnew", "Qs", "QWLS", "ZK", "ZLWLS", "ZV", "ZWLS", "ZWLSR"],
    "colour": ["#1B9E77", "#D95F02", "#7570B3", "#E7298A", "#66A61E", "#E6AB02", "#A6761D",
               "#666666"],
    "linetype": ["dashed", "solid", "solid", "dashed", "solid", "dotted", "solid", "dotted"],
    "marker": ["D", "o", "s", "^", "+", "x", "s", "s"],
    "filled": [False, True, False, False, True, True, False, True],
})

STRIP_COLOUR = "#D9D9D9"


def size_plot_data(rates):
    """The values a size figure plots.

    Parameters: rates (rejection rates of the size runs of one design,
    `read_blocks()`).
    Returns: data frame ordered by pi setting, k, C and test: pi (label of
    the pi setting), k, C, test, size (four decimals, text).
    """
    labels = {name: setting["label"] for name, setting in PI_SETTINGS["size"].items()}
    return pd.DataFrame({"pi": [labels[pi] for pi in rates["pi"]], "k": rates["k"].to_numpy(),
                         "C": rates["C"].to_numpy(), "test": rates["test"].to_numpy(),
                         "size": ["%.4f" % rate for rate in rates["rate"]]})


def size_figure(plot_data, file, settings=PAPER):
    """Draw a size figure.

    Parameters: plot_data (data frame of `size_plot_data()`), file (path of
    the pdf file), settings (settings of the paper: alpha, figure_size).
    Returns: the figure.
    """
    d = plot_data.copy()
    d["size"] = d["size"].astype(float)
    pis = list(dict.fromkeys(d["pi"]))
    ks = sorted(d["k"].unique())
    side = settings["figure_size"]
    plt.rcParams.update({"font.size": 8, "pdf.fonttype": 42})
    fig, axes = plt.subplots(len(ks), len(pis), figsize=(side, side), sharex=True, sharey=True,
                             squeeze=False)
    for r, k in enumerate(ks):
        for c, pi in enumerate(pis):
            ax = axes[r][c]
            panel = d[(d["k"] == k) & (d["pi"] == pi)]
            ax.axhline(settings["alpha"], color="black", linestyle="dashed", linewidth=0.8)
            for style in TEST_STYLES.itertuples(index=False):
                line = panel[panel["test"] == style.test].sort_values("C")
                ax.plot(line["C"], line["size"], color=style.colour, linestyle=style.linetype,
                        marker=style.marker, markersize=3.5, linewidth=0.9, label=style.test,
                        markerfacecolor=style.colour if style.filled else "none")
            ax.grid(True, color="#EBEBEB", linewidth=0.6)
            ax.set_axisbelow(True)
            ax.tick_params(labelsize=6.4)
            if r == 0:  # strip above the column
                ax.add_patch(Rectangle((0, 1), 1, 0.08, transform=ax.transAxes, clip_on=False,
                                       facecolor=STRIP_COLOUR, edgecolor="black", linewidth=0.6))
                ax.text(0.5, 1.04, pi, transform=ax.transAxes, ha="center", va="center",
                        fontsize=6.4)
            if c == len(pis) - 1:  # strip right of the row
                ax.add_patch(Rectangle((1, 0), 0.08, 1, transform=ax.transAxes, clip_on=False,
                                       facecolor=STRIP_COLOUR, edgecolor="black", linewidth=0.6))
                ax.text(1.04, 0.5, f"K = {k}", transform=ax.transAxes, ha="center", va="center",
                        rotation=270, fontsize=6.4)
    fig.supxlabel("C", fontsize=8)
    fig.supylabel("Size", fontsize=8)
    handles, names = axes[0][0].get_legend_handles_labels()
    fig.legend(handles, names, title="Test", loc="center right", frameon=False, fontsize=6.4,
               title_fontsize=8)
    fig.subplots_adjust(left=0.08, right=0.86, bottom=0.07, top=0.95, wspace=0.06, hspace=0.06)
    fig.savefig(file)
    return fig
