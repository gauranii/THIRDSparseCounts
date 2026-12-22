# -----------------------------------------------------------------------------
# File:    checks/check_figures.py
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328.
# Purpose: Compare the size figures with the values plotted in the figures
#          of the paper (checks/figure_values.csv, 720 values per figure;
#          row and column of the panel, test and position on the line, all
#          from 1) and with the 720 values read from each file the scripts
#          draw: both are compared with the values the scripts plot
#          (results/fig<N>_*.csv).
# Usage:   python3 checks/check_figures.py <results dir> <figures dir>
#          <checks output dir>
#          Run from the repository root. Standard library only.
# Outputs: <checks output dir>/figures.csv (figure, check, points, equal,
#          max_diff, status); prints one line per check; exit status 1 if a
#          figure differs. A value read from a figure file is exact to about
#          0.00005, so two values are equal when they differ by at most
#          0.0001. A figure whose values are not in the results folder is
#          reported as not built.
# -----------------------------------------------------------------------------
import csv
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from pdf_data import size_lines  # noqa: E402

results, figures, out = sys.argv[1:4]
os.makedirs(out, exist_ok=True)

FIGURES = {"Figure 1": ("fig1_size_exponential.csv", "Fig1_size_n1-exponential.pdf"),
           "Figure 2": ("fig2_size_step25.csv", "Fig2_size_n1-step25.pdf"),
           "Figure 3": ("fig3_size_step5.csv", "Fig3_size_n1-step5.pdf")}
PAPER = os.path.join(HERE, "figure_values.csv")
TOLERANCE = 0.0001
NOT_BUILT = "not built: no stored runs in archive/"


def paper_lines(figure):
    """The values plotted in a figure of the paper (checks/figure_values.csv).

    Returns: dict {(row, column, test): [ten sizes]}, rows and columns from 0,
    as size_lines() returns for a pdf file.
    """
    lines = {}
    for row in csv.DictReader(open(PAPER)):
        if row["figure"] == figure:
            key = (int(row["row"]) - 1, int(row["column"]) - 1, row["test"])
            lines.setdefault(key, {})[int(row["position"])] = float(row["value"])
    return {key: [line[position] for position in sorted(line)] for key, line in lines.items()}


def compare(values, lines):
    """Compare plotted values with the lines of a figure.

    Returns: points, equal, largest absolute difference.
    """
    rows = list(csv.DictReader(open(values)))
    pis = list(dict.fromkeys(row["pi"] for row in rows))
    ks = sorted({int(row["k"]) for row in rows})
    equal, worst = 0, 0.0
    for row in rows:
        key = (ks.index(int(row["k"])), pis.index(row["pi"]), row["test"])
        if key not in lines:
            continue
        diff = abs(lines[key][int(row["C"]) - 1] - float(row["size"]))
        worst = max(worst, diff)
        equal += diff <= TOLERANCE + 1e-9
    return len(rows), equal, worst


report = []
for figure, (values, drawn) in FIGURES.items():
    values = os.path.join(results, values)
    drawn = os.path.join(figures, drawn)
    checks = [("figure of the paper", PAPER, lambda: paper_lines(figure)),
              ("figure drawn by the script", drawn, lambda: size_lines(drawn))]
    for check, source, lines in checks:
        if not os.path.exists(values) or not os.path.exists(source):
            report.append({"figure": figure, "check": check, "points": 720, "equal": "",
                           "max_diff": "", "status": NOT_BUILT})
            continue
        points, equal, worst = compare(values, lines())
        report.append({"figure": figure, "check": check, "points": points, "equal": equal,
                       "max_diff": f"{worst:.5f}", "status": "OK" if points == equal else "FAIL"})

with open(os.path.join(out, "figures.csv"), "w", newline="") as handle:
    writer = csv.DictWriter(handle, ["figure", "check", "points", "equal", "max_diff", "status"],
                            lineterminator="\n")
    writer.writeheader()
    writer.writerows(report)

for line in report:
    print(f"{line['figure']:9} {line['check']:27} points {line['points']:>4}  "
          f"equal {line['equal']!s:>4}  max diff {line['max_diff'] or '-':>8}  {line['status']}")
sys.exit(1 if any(line["status"] == "FAIL" for line in report) else 0)
