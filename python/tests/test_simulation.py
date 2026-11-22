# -----------------------------------------------------------------------------
# File:    python/tests/test_simulation.py
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328.
# Purpose: Unit tests of riskdiff/simulation.py: one block, the stored runs
#          and the tables made from them; with the marker against_r the
#          counts of a block compared with R under the same seed.
# Usage:   python -m pytest python/tests
# -----------------------------------------------------------------------------
import os

import numpy as np
import pytest
from conftest import ROOT, run_r

from riskdiff.designs import blocks
from riskdiff.setup import project_paths
from riskdiff.simulation import (power_table, read_blocks, run_blocks, runs_folder,
                                 simulate_block, simulated_rates)
from riskdiff.tests import TEST_NAMES


def test_simulate_block_returns_counts_per_grid_value():
    run = simulate_block("size", "step5", "constant", 10, 20)
    assert list(run.columns) == ["C"] + TEST_NAMES + ["B", "discarded"]
    assert list(run["C"]) == list(range(1, 11))
    counts = run[TEST_NAMES].to_numpy()
    assert counts.min() >= 0 and counts.max() <= 20
    assert list(run["B"]) == [20] * 10
    assert run.equals(simulate_block("size", "step5", "constant", 10, 20))
    assert not run.equals(simulate_block("size", "step5", "constant", 10, 20, seed=1))


def test_simulate_block_power_grid():
    run = simulate_block("power", "exponential", "uniform_wide", 15, 5)
    assert list(run["u"][:3]) == [0.05, 0.0556, 0.0611]
    assert run[TEST_NAMES].to_numpy().max() <= 5


def test_simulate_block_discards_and_redraws():
    run = simulate_block("size", "step5", "constant", 3, 5)
    assert run["discarded"].sum() > 0  # three small studies, pi = 0.01: many draws lack events
    assert list(run["B"]) == [5] * 10
    # set.seed(8791) in R: simulate_block("size", "step5", "constant", 3, 5)$discarded
    assert list(run["discarded"]) == [7, 6, 6, 2, 3, 0, 0, 2, 0, 0]


def test_runs_folder():
    paths = {"archive": "/repo/archive", "output": "/out", "results": "/out/results"}
    assert runs_folder("size", {"rerun": False, "B": 200}, paths) == "/repo/archive/size"
    assert runs_folder("power", {"rerun": True, "B": 10000}, paths) == "/out/archive/power"
    assert runs_folder("size", {"rerun": True, "B": 200}, paths) == "/out/results/runs/B200/size"


def test_run_blocks_and_read_blocks(tmp_path, capsys):
    folder = str(tmp_path / "size")
    block_table = blocks("size", "step5").iloc[:2]
    files = run_blocks("size", block_table, folder, B=10)
    assert [os.path.basename(f) for f in files] == list(block_table["file"])
    with open(files[0]) as handle:
        assert handle.readline() == "C,QWLS,ZWLS,ZLWLS,ZWLSR,ZV,ZK,Qs,Tnew,B,discarded\n"
    rates = read_blocks("size", block_table, folder)
    assert len(rates) == 2 * 10 * 8
    assert list(rates.columns) == ["design", "pi", "k", "table", "C", "test", "count", "B", "rate"]
    assert np.array_equal(rates["rate"], rates["count"] / 10)
    assert list(rates["test"][:8]) == TEST_NAMES
    first = simulate_block("size", "step5", "constant", 10, 10)
    assert list(rates["count"][:8]) == list(first.loc[0, TEST_NAMES])
    with pytest.raises(SystemExit, match="1 stored runs not found"):
        read_blocks("size", blocks("size", "step5").iloc[:3], folder)
    assert "wrote" in capsys.readouterr().out


def test_run_blocks_gives_the_same_files_with_two_processes(tmp_path):
    block_table = blocks("size", "exponential").iloc[:2]
    a = run_blocks("size", block_table, str(tmp_path / "one"), B=5, cores=1)
    b = run_blocks("size", block_table, str(tmp_path / "two"), B=5, cores=2)
    assert [open(f).read() for f in a] == [open(f).read() for f in b]


def test_simulated_rates_and_power_table(tmp_path):
    paths = project_paths(ROOT, str(tmp_path))
    rates = simulated_rates("power", "step5", {"rerun": True, "B": 4, "cores": 1}, paths)
    assert os.path.exists(tmp_path / "results" / "runs" / "B4" / "power"
                          / "n1-step5_pi-constant_k10.csv")
    assert sorted(rates["table"].unique()) == [13, 14, 15]
    table = power_table(rates, 14)
    assert list(table.columns) == ["k", "u"] + TEST_NAMES
    assert list(table["k"]) == [10] * 10 + [15] * 10 + [20] * 10
    assert list(table["u"][:3]) == [0.05, 0.0556, 0.0611]
    assert table["Tnew"].str.fullmatch(r"[01]\.[0-9]{4}").all()
    part = rates[(rates["table"] == 14) & (rates["test"] == "QWLS")]
    assert np.allclose(table["QWLS"].astype(float), part["rate"])
    with pytest.raises(SystemExit, match="stored runs not found"):
        simulated_rates("power", "step5", {"rerun": False, "B": 4, "cores": 1},
                        project_paths(str(tmp_path / "empty"), str(tmp_path)))


@pytest.mark.against_r
@pytest.mark.parametrize("kind,design,pi,k", [("size", "exponential", "constant", 10),
                                              ("size", "step25", "uniform_wide", 20),
                                              ("power", "step5", "uniform_narrow", 15)])
def test_simulate_block_equals_r(kind, design, pi, k):
    code = (f'source("R/setup.R"); run <- simulate_block("{kind}", "{design}", "{pi}", {k}, 60);'
            'write.table(run, quote = FALSE, row.names = FALSE, col.names = FALSE)')
    r_run = np.array([line.split() for line in run_r(code)], dtype=float)
    run = simulate_block(kind, design, pi, k, 60)
    assert np.array_equal(run.to_numpy(dtype=float), r_run)
