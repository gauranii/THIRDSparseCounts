# -----------------------------------------------------------------------------
# File:    checks/write_results.py
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328.
# Purpose: Write the comparison of the outputs with the paper as Markdown
#          from the tables checks/check_tables.py and checks/check_figures.py
#          wrote.
# Usage:   python3 checks/write_results.py <checks output dir> > checks/RESULTS.md
#          Standard library only.
# -----------------------------------------------------------------------------
import csv
import os
import sys

folder = sys.argv[1]


def rows(name):
    path = os.path.join(folder, name)
    return list(csv.DictReader(open(path))) if os.path.exists(path) else []


def table(header, lines):
    print("| " + " | ".join(header) + " |")
    print("|" + "|".join("---" for _ in header) + "|")
    for line in lines:
        print("| " + " | ".join(str(cell) if cell != "" else "-" for cell in line) + " |")
    print()


NAMES = {"table3": "Table 3", "table4": "Table 4", "table5": "Table 5", "table6": "Table 6",
         **{f"table{n}": f"Table {n}" for n in range(7, 16)}}

tables = rows("tables.csv")
figures = rows("figures.csv")
everything = tables + figures
failed = [r for r in everything if r["status"] == "FAIL"]
waiting = [r for r in everything if r["status"].startswith("not built")]

print("# Comparison with the paper")
print()
print("Written by `bash checks/run_checks.sh`, which builds every table and figure with the")
print("default settings of its script and compares each with the paper by code.")
print()
if failed:
    print(f"**{len(failed)} of {len(everything)} checks differ.**")
elif waiting:
    print(f"{len(everything) - len(waiting)} checks agree; {len(waiting)} are not built "
          "because `archive/` has no stored runs.")
else:
    print(f"All {len(everything)} checks agree.")
print()

print("## Tables")
print()
print("Cells compared with the published paper (Tables 3 to 6) and with the power tables of")
print("the manuscript of 2018-05-28 (Tables 7 to 15). `data/*.csv` are the files the study")
print("tables are made from. Table 1 lists settings and Table 2 is a summary in words; they")
print("have no numbers to compare.")
print()
table(["Output", "Cells", "Equal", "Largest difference", "Status"],
      [(NAMES.get(r["output"], f"`{r['output']}`"), r["cells"], r["equal"], r["max_diff"],
        r["status"]) for r in tables])

columns = rows("table6_columns.csv")
if columns:
    print("Columns of Table 6, compared in the printed order:")
    print()
    table(["Paper column", "Repository column"],
          [(r["paper column"], r["repository column"]) for r in columns])

print("## Figures")
print()
print("The 720 values each figure plots (8 tests, 10 values of C, 9 panels), compared with")
print("the values read from the figure file of 2018-01-23 and from the file the script")
print("draws. A value read from a pdf file is exact to about 0.00005; two values are equal")
print("when they differ by at most 0.0001.")
print()
table(["Figure", "Compared with", "Points", "Equal", "Largest difference", "Status"],
      [(r["figure"], r["check"], r["points"], r["equal"], r["max_diff"], r["status"])
       for r in figures])
