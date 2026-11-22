# -----------------------------------------------------------------------------
# File:    checks/check_tables.py
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328.
# Purpose: Compare the tables the scripts write with the paper
#          (checks/paper_values.csv): the study data of Tables 3 to 5, the
#          p-values of Table 6 (column by column in the printed order) and
#          the powers of Tables 7 to 15. Also compare data/*.csv with
#          Tables 3 to 5.
# Usage:   python3 checks/check_tables.py <results dir> <checks output dir>
#          Run from the repository root. Standard library only.
# Outputs: <checks output dir>/tables.csv (output, cells, equal, max_diff,
#          status) and table6_columns.csv (paper column, repository column);
#          prints one line per table; exit status 1 if a table differs. A
#          table whose file is not in the results folder is reported as not
#          built.
# -----------------------------------------------------------------------------
import csv
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
results, out = sys.argv[1:3]
os.makedirs(out, exist_ok=True)

FILES = {"table3": "table3_niel_weise.csv", "table4": "table4_hornbuckle.csv",
         "table5": "table5_pursnani.csv", "table6": "table6_pvalues.csv",
         **{f"table{n}": f"table{n}_power.csv" for n in range(7, 16)}}
DATA = {"table3": "niel_weise.csv", "table4": "hornbuckle.csv", "table5": "pursnani.csv"}
NOT_BUILT = "not built: no stored runs in archive/"

paper = {}
for row in csv.DictReader(open(os.path.join(HERE, "paper_values.csv"))):
    paper.setdefault(row["output"], []).append(row)


def read(path):
    with open(path, newline="") as handle:
        return list(csv.reader(handle))


def compare(output):
    """Compare one table with the paper. Returns: cells, equal, max_diff."""
    table = read(os.path.join(results, FILES[output]))
    header, body = table[0], table[1:]
    rows = list(dict.fromkeys(cell["row"] for cell in paper[output]))
    if len(rows) != len(body):
        return len(paper[output]), 0, ""
    equal, worst = 0, None
    for cell in paper[output]:
        ours = body[rows.index(cell["row"])]
        if output in DATA or output == "table6":
            value = ours[int(cell["position"])]  # after the row label
        else:
            value = ours[header.index(cell["column"])]
        if "/" in cell["value"]:
            same = value == cell["value"]
        else:
            diff = abs(float(value) - float(cell["value"]))
            worst = diff if worst is None else max(worst, diff)
            same = diff < 5e-5
        equal += same
    return len(paper[output]), equal, "" if worst is None else f"{worst:.4f}"


def compare_data(output):
    """Compare data/<name>.csv with the paper. Returns: cells, equal."""
    body = read(os.path.join(HERE, "..", "data", DATA[output]))[1:]
    rows = list(dict.fromkeys(cell["row"] for cell in paper[output]))
    equal = 0
    for cell in paper[output]:
        line = body[rows.index(cell["row"])]
        start = 1 + 2 * (int(cell["position"]) - 1)
        equal += f"{line[start]}/{line[start + 1]}" == cell["value"] and line[0] == cell["row"]
    return len(paper[output]), equal


report = []
for output in FILES:
    if not os.path.exists(os.path.join(results, FILES[output])):
        report.append({"output": output, "cells": len(paper[output]), "equal": "", "max_diff": "",
                       "status": NOT_BUILT})
        continue
    cells, equal, worst = compare(output)
    report.append({"output": output, "cells": cells, "equal": equal, "max_diff": worst,
                   "status": "OK" if cells == equal else "FAIL"})
    if output in DATA:
        cells, equal = compare_data(output)
        report.append({"output": f"data/{DATA[output]}", "cells": cells, "equal": equal,
                       "max_diff": "", "status": "OK" if cells == equal else "FAIL"})

with open(os.path.join(out, "tables.csv"), "w", newline="") as handle:
    writer = csv.DictWriter(handle, ["output", "cells", "equal", "max_diff", "status"],
                            lineterminator="\n")
    writer.writeheader()
    writer.writerows(report)

if os.path.exists(os.path.join(results, FILES["table6"])):
    ours = read(os.path.join(results, FILES["table6"]))[0][1:]
    theirs = list(dict.fromkeys(cell["column"] for cell in paper["table6"]))
    with open(os.path.join(out, "table6_columns.csv"), "w", newline="") as handle:
        writer = csv.writer(handle, lineterminator="\n")
        writer.writerow(["paper column", "repository column"])
        writer.writerows(zip(theirs, ours))

for line in report:
    print(f"{line['output']:22} cells {line['cells']:>4}  equal {line['equal']!s:>4}  "
          f"max diff {line['max_diff'] or '-':>6}  {line['status']}")
sys.exit(1 if any(line["status"] == "FAIL" for line in report) else 0)
