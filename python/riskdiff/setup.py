# -----------------------------------------------------------------------------
# File:    python/riskdiff/setup.py
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328.
#          All figures and tables.
# Purpose: Loaded first by every script: the settings of the paper, the
#          project paths, the command line parser, and the helpers that write
#          and print a table the same way as the R code.
# Inputs:  None.
# Outputs: None.
# Usage:   from riskdiff.setup import *   # in a script under python/scripts/
# Source:  R/setup.R.
# -----------------------------------------------------------------------------
import math
import os
import re
import sys
import time

REPO_ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))

# ----- Settings of the paper, passed to the functions as `settings` -----
PAPER = {
    "seed": 8791,       # seed of every simulation block
    "alpha": 0.05,      # significance level
    "B": 10000,         # replications per grid value
    "figure_size": 7,   # width and height of every figure, inches
}


# ----- Paths -----

def project_paths(root, output=None):
    """Folders of the project.

    Parameters: root (repository root), output (folder in which results/ and
    figures/ are written; RISKDIFF_OUTPUT, else the root, by default).
    Returns: dict of paths: data, archive, output, results, figures.
    """
    output = output or os.environ.get("RISKDIFF_OUTPUT", root)
    return {"data": os.path.join(root, "data"),
            "archive": os.path.join(root, "archive"),
            "output": output,
            "results": os.path.join(output, "results"),
            "figures": os.path.join(output, "figures")}


PATHS = project_paths(REPO_ROOT)


def output_file(folder, name):
    """Path of an output file, creating its folder when needed.

    Parameters: folder (output folder), name (file name).
    Returns: the path folder/name.
    """
    os.makedirs(folder, exist_ok=True)
    return os.path.join(folder, name)


# ----- Command line -----

def script_header(file):
    """The header comment of a script, without the comment signs.

    Parameters: file (path of the script).
    Returns: list with one element per line of the header.
    """
    with open(file) as handle:
        lines = handle.read().splitlines()
    rules = [i for i, line in enumerate(lines) if re.fullmatch(r"# -{20,}", line)]
    if len(rules) < 2:
        return []
    return [re.sub(r"^# ?", "", line) for line in lines[rules[0] + 1:rules[1]]]


def parse_args(defaults=None, args=None, script=None):
    """Read `--name=value` arguments and bare `--name` flags.

    Every script accepts `--help` (print the header of the script and stop).

    Parameters: defaults (dict of options and their default values; a value
    given on the command line is converted to the type of its default, a
    flag sets a boolean default to True), args (command line arguments),
    script (path of the script, for --help).
    Returns: `defaults` with the values given on the command line.
    """
    args = sys.argv[1:] if args is None else args
    script = sys.argv[0] if script is None else script
    if "--help" in args:
        print("\n".join(script_header(script)))
        raise SystemExit(0)
    opts = dict(defaults or {})
    for arg in args:
        pair = re.fullmatch(r"--([A-Za-z_]+)(=(.*))?", arg)
        if pair is None:
            raise SystemExit("arguments must look like --name=value or --name")
        name, is_flag = pair.group(1), pair.group(2) is None
        if name not in opts:
            raise SystemExit(f"unknown argument --{name}")
        if is_flag != isinstance(opts[name], bool):
            raise SystemExit(f"--{name} " + ("needs a value" if is_flag else "takes no value"))
        opts[name] = True if is_flag else type(opts[name])(pair.group(3))
    return opts


def simulation_options(settings=PAPER):
    """Default options of a script that reads or reruns simulations.

    --rerun recomputes the simulation blocks instead of reading the stored
    runs, --B sets the replications per grid value, --cores the number of
    blocks computed at the same time.

    Parameters: settings (settings of the paper, B).
    Returns: dict of defaults for `parse_args()`.
    """
    return {"rerun": False, "B": settings["B"], "cores": 2}


def log_message(msg, *values):
    """Print a time-stamped message.

    Parameters: msg (format of the message, as for the % operator), values
    (values for the format).
    Returns: None.
    """
    print(time.strftime("%Y-%m-%d %H:%M:%S"), "-", msg % values, flush=True)


# ----- Tables -----

def table_cells(table):
    """The cells of a table as text.

    A whole number is written without decimals, another number with up to
    15 significant digits, a missing value as NA.

    Parameters: table (data frame).
    Returns: list of rows (lists of text), the first is the header.
    """
    def cell(value):
        if value is None:
            return "NA"
        if isinstance(value, str):
            return value
        value = float(value)
        if math.isnan(value):
            return "NA"
        return str(int(value)) if value == int(value) else "%.15g" % value

    rows = [[str(name) for name in table.columns]]
    for record in table.itertuples(index=False, name=None):
        rows.append([cell(value) for value in record])
    return rows


def write_csv(table, file):
    """Write a table as a csv file.

    A cell with a comma or a quotation mark is put in quotation marks.

    Parameters: table (data frame), file (path).
    Returns: None.
    """
    def field(text):
        return '"' + text.replace('"', '""') + '"' if re.search(r'[,"]', text) else text

    with open(file, "w", newline="") as handle:
        for row in table_cells(table):
            handle.write(",".join(field(text) for text in row) + "\n")


def print_table(table):
    """Print a table: the first column left-aligned, the others
    right-aligned.

    Parameters: table (data frame).
    Returns: None.
    """
    rows = table_cells(table)
    widths = [max(len(row[j]) for row in rows) for j in range(len(rows[0]))]
    for row in rows:
        cells = [row[0].ljust(widths[0])] + [text.rjust(width)
                                             for text, width in zip(row[1:], widths[1:])]
        print("  ".join(cells).rstrip())
