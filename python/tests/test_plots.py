# -----------------------------------------------------------------------------
# File:    python/tests/test_plots.py
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328.
# Purpose: Unit tests of riskdiff/plots.py: the values a size figure plots
#          and the figure file.
# Usage:   python -m pytest python/tests
# -----------------------------------------------------------------------------
import os

import pandas as pd

from riskdiff.designs import blocks
from riskdiff.plots import TEST_STYLES, size_figure, size_plot_data
from riskdiff.tests import TEST_NAMES


def example_rates():
    rows = []
    for block in blocks("size", "step5").to_dict("records"):
        for c in range(1, 11):
            for i, test in enumerate(TEST_NAMES):
                rows.append({"design": "step5", "pi": block["pi"], "k": block["k"], "table": None,
                             "C": c, "test": test, "count": 10 * i + c, "B": 1000})
    rates = pd.DataFrame(rows)
    rates["rate"] = rates["count"] / rates["B"]
    return rates


def test_test_styles_has_a_style_for_every_test():
    assert set(TEST_STYLES["test"]) == set(TEST_NAMES)
    assert TEST_STYLES["colour"].is_unique


def test_size_plot_data_labels_the_pi_settings():
    d = size_plot_data(example_rates())
    assert list(d.columns) == ["pi", "k", "C", "test", "size"]
    assert len(d) == 9 * 10 * 8
    assert list(dict.fromkeys(d["pi"])) == ["0.01 x 1K", "U(0.001, 0.05)", "U(0.001, 0.20)"]
    assert list(d["size"][:2]) == ["0.0010", "0.0110"]


def test_size_figure_writes_a_pdf_with_nine_panels(tmp_path):
    file = str(tmp_path / "figure.pdf")
    fig = size_figure(size_plot_data(example_rates()), file)
    assert os.path.getsize(file) > 5000
    assert len(fig.axes) == 9
    lines = fig.axes[0].get_lines()
    assert len(lines) == 9  # the level and the eight tests
    assert list(lines[1].get_ydata()) == [0.071, 0.072, 0.073, 0.074, 0.075, 0.076, 0.077, 0.078,
                                          0.079, 0.08]  # Tnew, the first of the legend
