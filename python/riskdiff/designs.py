# -----------------------------------------------------------------------------
# File:    python/riskdiff/designs.py
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328.
#          Table 1, Figures 1 to 3, Tables 7 to 15.
# Purpose: The settings of the simulations: the three designs of the sample
#          sizes n1, the three settings of the probabilities pi1 for the size
#          and for the power runs, the grids of C (n2 = C n1) and of u (upper
#          end of the risk differences), and the list of simulation blocks
#          (one block = one design, one pi setting, one k).
# Inputs:  None.
# Outputs: None.
# Usage:   from riskdiff.designs import n1_design, blocks
# Source:  R/designs.R.
# -----------------------------------------------------------------------------
import numpy as np
import pandas as pd

from . import rng
from .rmath import r_seq

# The designs of n1, in the order of Figures 1, 2, 3.
N1_DESIGNS = {
    "exponential": {"figure": 1, "file": "n1-exponential",
                    "formula": "n1i = 20 x 2^((i - 1) mod 7), 1 <= i <= k"},
    "step25": {"figure": 2, "file": "n1-step25", "first": 50, "step": 25,
               "formula": "n11 = 50, n1i = n1,i-1 + 25 i, 2 <= i <= k"},
    "step5": {"figure": 3, "file": "n1-step5", "first": 15, "step": 5,
              "formula": "n11 = 15, n1i = n1,i-1 + 5 i, 2 <= i <= k"},
}

# The settings of pi1: constant, or drawn from a uniform distribution.
PI_SETTINGS = {
    "size": {
        "constant": {"file": "pi-constant", "value": 0.01, "label": "0.01 x 1K"},
        "uniform_narrow": {"file": "pi-uniform-0.001-0.05", "lower": 0.001, "upper": 0.05,
                           "label": "U(0.001, 0.05)"},
        "uniform_wide": {"file": "pi-uniform-0.001-0.20", "lower": 0.001, "upper": 0.20,
                         "label": "U(0.001, 0.20)"},
    },
    "power": {
        "constant": {"file": "pi-constant", "value": 0.01, "label": "0.01 x 1K"},
        "uniform_narrow": {"file": "pi-uniform-0.005-0.01", "lower": 0.005, "upper": 0.01,
                           "label": "U(0.005, 0.01)"},
        "uniform_wide": {"file": "pi-uniform-0.005-0.20", "lower": 0.005, "upper": 0.20,
                         "label": "U(0.005, 0.20)"},
    },
}

K_VALUES = [10, 15, 20]  # numbers of studies
XI_LOWER = -0.005        # smallest risk difference of the power runs
FIRST_POWER_TABLE = 7    # Tables 7 to 15: design by pi setting


def generate_n(k, first, step):
    """Sample sizes that start at `first` and grow by `step` times the index.

    Parameters: k (number of studies), first (sample size of study 1), step
    (n_(i+1) = n_i + step * i).
    Returns: float array of length k.
    """
    output = np.zeros(k)
    output[0] = first
    for i in range(1, k):
        output[i] = output[i - 1] + step * i
    return output


def n1_design(design, k):
    """Sample sizes n1 of a design.

    Parameters: design ("exponential", "step25" or "step5"), k (number of
    studies).
    Returns: float array of length k.
    """
    if design == "exponential":
        return 20 * 2.0 ** (np.arange(k) % 7)
    if design not in N1_DESIGNS:
        raise ValueError(f"unknown design: {design}")
    d = N1_DESIGNS[design]
    return generate_n(k, d["first"], d["step"])


def draw_pi(setting, k):
    """Probabilities pi1 of a setting.

    A uniform setting draws k new random numbers.

    Parameters: setting (one element of PI_SETTINGS["size"] or
    PI_SETTINGS["power"]), k (number of studies).
    Returns: float array of length k.
    """
    # Draws from the stream of the block, started by set_seed(8791) in simulate_block(); the
    # order of the draws is what reproduces the 2018 runs.
    if "value" in setting:
        return np.full(k, setting["value"])
    return rng.runif(k, setting["lower"], setting["upper"])


def grid_values(kind):
    """Grid of the simulations.

    Parameters: kind ("size": C = 1, ..., 10 with n2 = C n1; "power": ten
    values of u from 0.05 to 0.10).
    Returns: float array of length 10.
    """
    if kind == "size":
        return np.arange(1.0, 11.0)
    return r_seq(0.05, 0.10, 10)


def xi_grid(u, k):
    """Risk differences of the power runs.

    Parameters: u (largest risk difference), k (number of studies).
    Returns: k equally spaced values from -0.005 to u.
    """
    return r_seq(XI_LOWER, u, k)


def grid_name(kind):
    """Name of the grid column in the stored runs.

    Parameters: kind ("size" or "power"). Returns: "C" or "u".
    """
    return "C" if kind == "size" else "u"


def blocks(kind, designs=None):
    """The simulation blocks of a kind of run.

    Parameters: kind ("size" or "power"), designs (designs to list; all
    three by default).
    Returns: data frame with one row per block, ordered by design, pi
    setting and k: design, pi, k, table (number of the power table, None for
    size), file (name of the stored run).
    """
    designs = list(N1_DESIGNS) if designs is None else ([designs] if isinstance(designs, str)
                                                         else list(designs))
    rows = []
    for design in designs:
        for index, (pi, setting) in enumerate(PI_SETTINGS[kind].items()):
            for k in K_VALUES:
                table = (FIRST_POWER_TABLE + 3 * (N1_DESIGNS[design]["figure"] - 1) + index
                         if kind == "power" else None)
                rows.append({"design": design, "pi": pi, "k": k, "table": table,
                             "file": f"{N1_DESIGNS[design]['file']}_{setting['file']}_k{k}.csv"})
    return pd.DataFrame(rows, columns=["design", "pi", "k", "table", "file"]).astype({"table": object})


def settings_table():
    """The settings of the size comparison (Table 1 of the paper).

    Returns: data frame with one row per design and pi setting: figure,
    design, n1, pi1, k, C.
    """
    rows = []
    for design, d in N1_DESIGNS.items():
        for pi in PI_SETTINGS["size"].values():
            rows.append({"figure": d["figure"], "design": design, "n1": d["formula"],
                         "pi1": pi["label"], "k": " ".join(str(k) for k in K_VALUES),
                         "C": " ".join(str(int(c)) for c in grid_values("size"))})
    return pd.DataFrame(rows)
