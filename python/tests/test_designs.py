# -----------------------------------------------------------------------------
# File:    python/tests/test_designs.py
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328.
# Purpose: Unit tests of riskdiff/designs.py: the designs of n1, the pi
#          settings, the grids and the list of simulation blocks.
# Usage:   python -m pytest python/tests
# -----------------------------------------------------------------------------
import numpy as np
import pytest

from riskdiff import rng
from riskdiff.designs import (N1_DESIGNS, PI_SETTINGS, blocks, draw_pi, generate_n, grid_name,
                              grid_values, n1_design, settings_table, xi_grid)


def test_generate_n_adds_the_step_times_the_index():
    assert np.array_equal(generate_n(5, 50, 25), [50, 75, 125, 200, 300])
    assert np.array_equal(generate_n(4, 15, 5), [15, 20, 30, 45])


def test_n1_design_gives_the_three_designs():
    assert np.array_equal(n1_design("exponential", 10),
                          [20, 40, 80, 160, 320, 640, 1280, 20, 40, 80])
    assert np.array_equal(n1_design("step25", 3), [50, 75, 125])
    assert np.array_equal(n1_design("step5", 3), [15, 20, 30])
    assert len(n1_design("step5", 20)) == 20
    assert list(N1_DESIGNS) == ["exponential", "step25", "step5"]
    with pytest.raises(ValueError, match="unknown design"):
        n1_design("other", 3)


def test_draw_pi_repeats_a_constant_and_draws_from_the_stream():
    assert np.array_equal(draw_pi(PI_SETTINGS["size"]["constant"], 4), [0.01] * 4)
    rng.set_seed(5)
    drawn = draw_pi(PI_SETTINGS["size"]["uniform_wide"], 6)
    rng.set_seed(5)
    assert np.array_equal(drawn, rng.runif(6, 0.001, 0.20))
    assert np.all((drawn > 0.001) & (drawn < 0.20))
    assert np.all(draw_pi(PI_SETTINGS["power"]["uniform_narrow"], 50) < 0.01)


def test_grids():
    assert np.array_equal(grid_values("size"), np.arange(1, 11))
    assert np.allclose(np.round(grid_values("power"), 4),
                       [0.05, 0.0556, 0.0611, 0.0667, 0.0722, 0.0778, 0.0833, 0.0889, 0.0944, 0.1])
    assert grid_name("size") == "C" and grid_name("power") == "u"
    xi = xi_grid(0.05, 12)
    assert xi[0] == -0.005 and xi[-1] == 0.05
    assert np.allclose(np.diff(xi), 0.055 / 11)


def test_blocks_lists_27_blocks_per_kind():
    size = blocks("size")
    assert len(size) == 27
    assert all(table is None for table in size["table"])
    assert size["file"].iloc[0] == "n1-exponential_pi-constant_k10.csv"
    assert size["file"].iloc[26] == "n1-step5_pi-uniform-0.001-0.20_k20.csv"
    assert size["file"].is_unique
    power = blocks("power")
    assert list(power["table"].value_counts(sort=False)) == [3] * 9
    assert list(power["table"].unique()) == list(range(7, 16))
    chosen = power[(power["design"] == "step25") & (power["pi"] == "uniform_wide")]
    assert list(chosen["table"]) == [12] * 3
    assert len(blocks("size", "step5")) == 9
    assert list(blocks("power", ["step5"])["table"].unique()) == [13, 14, 15]


def test_settings_table_has_one_row_per_design_and_pi_setting():
    table = settings_table()
    assert len(table) == 9
    assert list(table["figure"]) == [1, 1, 1, 2, 2, 2, 3, 3, 3]
    assert list(table["pi1"][:3]) == ["0.01 x 1K", "U(0.001, 0.05)", "U(0.001, 0.20)"]
    assert set(table["k"]) == {"10 15 20"}
    assert set(table["C"]) == {"1 2 3 4 5 6 7 8 9 10"}
