# -----------------------------------------------------------------------------
# File:    checks/check_figures.py
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328.
# Purpose: Compare the size figures with the figure files of 2018-01-23
#          (checks/sources/): read the 720 plotted values of each 2018 file
#          and of each file the scripts draw, and compare both with the
#          values the scripts plot (results/fig<N>_*.csv).
# Usage:   python3 checks/check_figures.py <results dir> <figures dir>
#          <checks output dir>
#          Run from the repository root. Standard library only.
# Outputs: <checks output dir>/figures.csv (figure, check, points, equal,
#          max_diff, status); prints one line per check; exit status 1 if a
#          figure differs. A value read from a pdf file is exact to about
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

FIGURES = {"Figure 1": ("fig1_size_exponential.csv", "Fig1_size_n1-exponential.pdf",
                        "Fig1_size_2018-01-23.pdf"),
           "Figure 2": ("fig2_size_step25.csv", "Fig2_size_n1-step25.pdf",
                        "Fig2_size_2018-01-23.pdf"),
           "Figure 3": ("fig3_size_step5.csv", "Fig3_size_n1-step5.pdf",
                        "Fig3_size_2018-01-23.pdf")}
TOLERANCE = 0.0001
NOT_BUILT = "not built: no stored runs in archive/"


def compare(values, pdf):
    """Compare plotted values with the lines of a pdf file.

    Returns: points, equal, largest absolute difference.
    """
    rows = list(csv.DictReader(open(values)))
    pis = list(dict.fromkeys(row["pi"] for row in rows))
    ks = sorted({int(row["k"]) for row in rows})
    lines = size_lines(pdf)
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
for figure, (values, drawn, published) in FIGURES.items():
    values = os.path.join(results, values)
    checks = [("figure of 2018-01-23", os.path.join(HERE, "sources", published)),
              ("figure drawn by the script", os.path.join(figures, drawn))]
    for check, pdf in checks:
        if not os.path.exists(values) or not os.path.exists(pdf):
            report.append({"figure": figure, "check": check, "points": 720, "equal": "",
                           "max_diff": "", "status": NOT_BUILT})
            continue
        points, equal, worst = compare(values, pdf)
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
