# -----------------------------------------------------------------------------
# File:    python/riskdiff/simulation.py
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328.
#          Figures 1 to 3, Tables 7 to 15.
# Purpose: The Monte Carlo runs: rejection counts of the eight tests at level
#          0.05 for one block (one design of n1, one pi setting, one k) over
#          the ten grid values, the stored runs (one csv file per block), and
#          the rejection rates read from them.
# Inputs:  archive/size/*.csv, archive/power/*.csv (stored runs).
# Outputs: with rerun, the stored runs of the blocks computed.
# Usage:   from riskdiff.simulation import simulate_block
#          simulate_block("size", "exponential", "constant", 10, 200)
# Source:  R/simulation.R.
# -----------------------------------------------------------------------------
import multiprocessing
import os

import numpy as np
import pandas as pd

from . import rng
from .designs import PI_SETTINGS, blocks, draw_pi, grid_name, grid_values, n1_design, xi_grid
from .rmath import r_round
from .setup import PAPER, log_message, write_csv
from .tests import TEST_NAMES, p_values


def simulate_block(kind, design, pi, k, B, seed=PAPER["seed"], alpha=PAPER["alpha"]):
    """Rejection counts of one block.

    The random numbers follow one stream from the seed: for every grid
    value, the probabilities of a uniform pi setting are drawn first, then
    pairs of binomial vectors until B of them give a p-value for every test.
    A pair for which some test has no p-value is discarded and drawn again.

    Parameters: kind ("size": equal risk differences, n2 = C n1; "power":
    risk differences from -0.005 to u, n2 = n1), design (design of n1:
    "exponential", "step25" or "step5"), pi (name of the pi setting in
    PI_SETTINGS[kind]), k (number of studies), B (number of replications per
    grid value), seed (set once at the start of the block), alpha (level of
    the tests).
    Returns: data frame with one row per grid value: C or u (rounded to four
    decimals), the rejection counts of the eight tests, B, discarded (number
    of discarded draws).
    """
    setting = PI_SETTINGS[kind][pi]
    grid = grid_values(kind)
    counts = np.zeros((len(grid), len(TEST_NAMES)), dtype=np.int64)
    discarded = np.zeros(len(grid), dtype=np.int64)

    rng.set_seed(seed)
    for i, value in enumerate(grid):
        prob1 = draw_pi(setting, k)
        n1 = n1_design(design, k)
        if kind == "size":
            prob2 = prob1 + np.zeros(k)
            n2 = value * n1
        else:
            prob2 = prob1 + xi_grid(value, k)
            n2 = n1

        b = 0
        while b < B:
            x1 = rng.rbinom(k, n1, prob1)
            x2 = rng.rbinom(k, n2, prob2)
            p = p_values(x1, x2, n1, n2)
            if np.any(np.isnan(p)):
                discarded[i] += 1
            else:
                counts[i] += p <= alpha
                b += 1

    out = pd.DataFrame(counts, columns=TEST_NAMES)
    out.insert(0, grid_name(kind), grid if kind == "size" else r_round(grid, 4))
    out["B"] = int(B)
    out["discarded"] = discarded
    return out


def runs_folder(kind, opts, paths, settings=PAPER):
    """Folder of the stored runs.

    The runs of the paper (B = 10000) are in archive/. A rerun with that B
    writes to archive/ of the output folder, a rerun with another B to
    results/runs/B<B>/.

    Parameters: kind ("size" or "power"), opts (options with rerun and B),
    paths (project paths), settings (settings of the paper, B).
    Returns: path of the folder.
    """
    if not opts["rerun"]:
        return os.path.join(paths["archive"], kind)
    if opts["B"] == settings["B"]:
        return os.path.join(paths["output"], "archive", kind)
    return os.path.join(paths["results"], "runs", f"B{opts['B']}", kind)


def _run_one(job):
    """Compute and store one block (a job of `run_blocks()`)."""
    kind, block, folder, B, seed, alpha = job
    result = simulate_block(kind, block["design"], block["pi"], block["k"], B, seed=seed,
                            alpha=alpha)
    file = os.path.join(folder, block["file"])
    write_csv(result, file)
    log_message("wrote %s", file)
    return file


def run_blocks(kind, block_table, folder, B, cores=1, settings=PAPER):
    """Compute blocks and store each as a csv file.

    The blocks run in parallel processes; each sets its own seed, so the
    result does not depend on the number of processes.

    Parameters: kind ("size" or "power"), block_table (rows of
    `blocks(kind)` to compute), folder (folder the files are written to), B
    (number of replications per grid value), cores (number of parallel
    processes), settings (settings of the paper: seed, alpha).
    Returns: the paths of the files written.
    """
    os.makedirs(folder, exist_ok=True)
    jobs = [(kind, row, folder, int(B), settings["seed"], settings["alpha"])
            for row in block_table.to_dict("records")]
    if cores <= 1:
        return [_run_one(job) for job in jobs]
    with multiprocessing.get_context("spawn").Pool(int(cores)) as pool:
        return pool.map(_run_one, jobs, chunksize=1)


def read_blocks(kind, block_table, folder):
    """Rejection rates of stored runs.

    Parameters: kind ("size" or "power"), block_table (rows of
    `blocks(kind)` to read), folder (folder of the stored runs).
    Returns: data frame in long form, ordered as block_table, grid value and
    test: design, pi, k, table, C or u, test, count, B, rate (count / B).
    """
    files = [os.path.join(folder, name) for name in block_table["file"]]
    missing = [file for file in files if not os.path.exists(file)]
    if missing:
        raise SystemExit(f"{len(missing)} stored runs not found, the first is {missing[0]}; "
                         "compute them with --rerun")
    rows = []
    for block, file in zip(block_table.to_dict("records"), files):
        run = pd.read_csv(file)
        for _, line in run.iterrows():
            for test in TEST_NAMES:
                rows.append({"design": block["design"], "pi": block["pi"], "k": block["k"],
                             "table": block["table"], grid_name(kind): line.iloc[0],
                             "test": test, "count": int(line[test]), "B": int(line["B"])})
    out = pd.DataFrame(rows)
    out["rate"] = out["count"] / out["B"]
    return out


def simulated_rates(kind, designs, opts, paths, settings=PAPER):
    """Rejection rates of the designs of a script.

    Parameters: kind ("size" or "power"), designs (designs of n1), opts
    (options with rerun, B, cores), paths (project paths), settings
    (settings of the paper).
    Returns: the data frame of `read_blocks()`.
    """
    block_table = blocks(kind, designs)
    folder = runs_folder(kind, opts, paths, settings)
    if opts["rerun"]:
        run_blocks(kind, block_table, folder, opts["B"], opts["cores"], settings)
    return read_blocks(kind, block_table, folder)


def power_table(rates, number):
    """One power table of the paper.

    Parameters: rates (rejection rates of the power runs, `read_blocks()`),
    number (number of the table, 7 to 15).
    Returns: data frame with one row per k and u: k, u, and the rejection
    rate of each test with four decimals (text).
    """
    part = rates[rates["table"] == number]
    out = part[["k", "u"]].drop_duplicates().reset_index(drop=True)
    for test in TEST_NAMES:
        out[test] = ["%.4f" % rate for rate in part.loc[part["test"] == test, "rate"]]
    return out
