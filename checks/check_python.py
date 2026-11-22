# -----------------------------------------------------------------------------
# File:    checks/check_python.py
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328.
# Purpose: Compare the files the R scripts and the Python scripts wrote
#          (checks/check_python.sh) and write the comparison as Markdown.
#          The csv files are compared byte for byte; the printed tables too.
#          Figure files are compared through the values they plot
#          (results/fig<N>_*.csv).
# Usage:   python checks/check_python.py <R dir> <Python dir> <B> > checks/PYTHON.md
#          Standard library only. Exit status 1 if a file differs or is
#          missing on one side.
# -----------------------------------------------------------------------------
import os
import sys

r_dir, py_dir, B = sys.argv[1:4]

PARTS = [("tables", "Tables 1 and 3 to 6"),
         ("rerun", f"All simulation blocks recomputed with B = {B} (seed 8791): rejection "
                   "counts of every block, values of Figures 1 to 3, Tables 7 to 15"),
         ("archive", "Figures 1 to 3 and Tables 7 to 15 from the stored runs")]


def files(root, suffix):
    """Paths under `root`, relative to it, that end in `suffix`."""
    found = []
    for folder, _, names in os.walk(root):
        found += [os.path.relpath(os.path.join(folder, name), root)
                  for name in names if name.endswith(suffix)]
    return sorted(found)


def printed(path):
    """A log without the time-stamped lines of the reruns."""
    with open(path) as handle:
        return [line for line in handle if " - wrote " not in line]


status = 0
lines = []
for part, text in PARTS:
    a, b = os.path.join(r_dir, part), os.path.join(py_dir, part)
    if not os.path.isdir(a):
        lines.append((text, "-", "-", "-", "not built: no stored runs in archive/"))
        continue
    names = files(a, ".csv")
    same_set = names == files(b, ".csv")
    equal = sum(os.path.exists(os.path.join(b, n))
                and open(os.path.join(a, n), "rb").read() == open(os.path.join(b, n), "rb").read()
                for n in names)
    cells = sum(sum(line.count(",") + 1 for line in open(os.path.join(a, n))) for n in names)
    logs = files(a, ".log")
    same_print = sum(os.path.exists(os.path.join(b, n))
                     and printed(os.path.join(a, n)) == printed(os.path.join(b, n)) for n in logs)
    ok = same_set and equal == len(names) and same_print == len(logs)
    status |= not ok
    lines.append((text, f"{equal} of {len(names)}", cells, f"{same_print} of {len(logs)}",
                  "OK" if ok else "FAIL"))

print("# Comparison of R with Python")
print()
print("Written by `bash checks/check_python.sh`, which builds the outputs with the R scripts")
print("and with the Python scripts and compares the files the two write, byte for byte.")
print("The Python code draws the same random numbers as R (set.seed, runif, rbinom), so a")
print("rerun gives the same rejection counts in both.")
print()
print("| Outputs | csv files equal | Cells in them | Printed outputs equal | Status |")
print("|---|---|---|---|---|")
for line in lines:
    print("| " + " | ".join(str(cell) for cell in line) + " |")
sys.exit(status)
