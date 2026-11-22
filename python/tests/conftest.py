# -----------------------------------------------------------------------------
# File:    python/tests/conftest.py
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328.
# Purpose: Settings of the pytest run of python/tests/: makes the package
#          `riskdiff` importable, names the marker against_r (the test runs
#          Rscript and compares with it; skipped when Rscript is not on the
#          PATH) and gives the tests their shared inputs.
# Usage:   python -m pytest python/tests
# -----------------------------------------------------------------------------
import os
import shutil
import subprocess
import sys

import numpy as np
import pytest

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
sys.path.insert(0, os.path.join(ROOT, "python"))

from riskdiff import rng  # noqa: E402


def pytest_configure(config):
    """Name the marker."""
    config.addinivalue_line("markers", "against_r: runs R and compares with it")


def pytest_collection_modifyitems(config, items):
    """Skip the comparisons with R when there is no R."""
    if shutil.which("Rscript") is None:
        for item in items:
            if "against_r" in item.keywords:
                item.add_marker(pytest.mark.skip(reason="Rscript is not on the PATH"))


@pytest.fixture(autouse=True)
def close_figures():
    """Close the figures a test opened."""
    yield
    if "matplotlib.pyplot" in sys.modules:
        sys.modules["matplotlib.pyplot"].close("all")


def run_r(code, *args):
    """Run R code from the repository root. Returns: the lines it prints."""
    done = subprocess.run(["Rscript", "-e", code, *[str(a) for a in args]], cwd=ROOT,
                          capture_output=True, text=True, check=True)
    return done.stdout.split("\n")[:-1]


def random_table(seed):
    """A random table of k studies: sparse counts, unequal sample sizes.

    Returns: x1, x2, n1, n2 (float arrays).
    """
    rng.set_seed(seed)
    k = 3 + int(rng.runif(1)[0] * 23)
    n1 = np.floor(rng.runif(k, 5, 3000))
    n2 = np.floor(rng.runif(k, 5, 3000))
    p = np.full(k, 0.004) if seed % 3 == 0 else rng.runif(k, 0.001, 0.3)
    return rng.rbinom(k, n1, p), rng.rbinom(k, n2, p), n1, n2


# A table of three studies of ten per arm: risk differences -0.1, 0, 0.1.
SMALL = ([1, 2, 3], [2, 2, 2], [10, 10, 10], [10, 10, 10])
