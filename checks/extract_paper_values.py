# -----------------------------------------------------------------------------
# File:    checks/extract_paper_values.py
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328.
# Purpose: Write checks/paper_values.csv, every number the checks compare
#          with: the study data of Tables 3 to 5 and the p-values of Table 6
#          from the text of the published paper, and the powers of Tables 7
#          to 15 from the tables of the manuscript of 2018-05-28.
# Inputs:  checks/sources/published_tables.txt (Tables 3 to 6 as pdftotext
#          -layout prints the published pdf), checks/sources/power_tables.tex
#          (the nine power tables of the manuscript, in the order of Tables
#          7 to 15).
# Outputs: checks/paper_values.csv with the columns output, row, column,
#          position (column number in the printed table), value.
# Usage:   python3 checks/extract_paper_values.py     (standard library only)
# -----------------------------------------------------------------------------
import csv
import os
import re

HERE = os.path.dirname(os.path.abspath(__file__))

# Column heads of Table 6 as printed, left to right.
TABLE6_COLUMNS = ["Tnew", "QWLS", "Z2WLS", "ZLWLS", "Z2WLSR", "Z2V", "Z2K", "Qs"]
# Column heads of the power tables, left to right, by the name of the test.
POWER_COLUMNS = ["QWLS", "ZWLS", "ZLWLS", "ZWLSR", "ZV", "ZK", "Qs", "Tnew"]
ARMS = {"table3": ["Treatment", "Control"], "table4": ["EFM given", "EFM not given"],
        "table5": ["PCI", "OMT"]}

COUNT = r"(\d[\d,]*/\d[\d,]*)"


def published_tables(path):
    """Rows (output, row, column, position, value) of Tables 3 to 6."""
    rows = []
    table = None
    for line in open(path, encoding="utf-8"):
        head = re.match(r"\s*Table (\d)\.", line)
        if head:
            table = "table" + head.group(1)
            continue
        if table in ARMS:
            m = re.match(r"\s*(\S.*?)\s+" + COUNT + r"\s+" + COUNT + r"\s*$", line)
            if m:
                for position, (arm, cell) in enumerate(zip(ARMS[table], m.groups()[1:]), 1):
                    rows.append((table, m.group(1), arm, position, cell.replace(",", "")))
        elif table == "table6":
            values = re.findall(r"\b\d\.\d{4}\b", line)
            if len(values) == len(TABLE6_COLUMNS):
                study = re.match(r"\s*(\S+) et al\.", line).group(1)
                study = study.replace("ë", "e") + " et al."
                for position, (column, value) in enumerate(zip(TABLE6_COLUMNS, values), 1):
                    rows.append((table, study, column, position, value))
    return rows


def power_tables(path, first=7):
    """Rows of the power tables, numbered from `first` in the order of the file."""
    rows = []
    number = first - 1
    k = None
    for line in open(path):
        if r"\begin{table}" in line:
            number += 1
            continue
        cells = [cell.strip() for cell in line.strip().rstrip("\\").split("&")]
        if len(cells) != 2 + len(POWER_COLUMNS) or not re.fullmatch(r"0\.\d+", cells[1]):
            continue
        if cells[0]:
            k = cells[0]
        for position, (column, value) in enumerate(zip(POWER_COLUMNS, cells[2:]), 1):
            rows.append((f"table{number}", f"k={k} u={cells[1]}", column, position, value))
    return rows


if __name__ == "__main__":
    rows = (published_tables(os.path.join(HERE, "sources", "published_tables.txt"))
            + power_tables(os.path.join(HERE, "sources", "power_tables.tex")))
    with open(os.path.join(HERE, "paper_values.csv"), "w", newline="") as handle:
        writer = csv.writer(handle, lineterminator="\n")
        writer.writerow(["output", "row", "column", "position", "value"])
        writer.writerows(rows)
    print(f"wrote {len(rows)} values to checks/paper_values.csv")
