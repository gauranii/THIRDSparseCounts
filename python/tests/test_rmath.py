# -----------------------------------------------------------------------------
# File:    python/tests/test_rmath.py
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328.
# Purpose: Unit tests of riskdiff/rmath.py: sums and products in R's order,
#          round(), seq(), the power operator and the upper tails.
# Usage:   python -m pytest python/tests
# -----------------------------------------------------------------------------
import math

import numpy as np
import pytest
from conftest import run_r

from riskdiff import rmath


def test_r_sum_adds_in_order():
    assert rmath.r_sum([1.0, 2.0, 3.5]) == 6.5
    assert rmath.r_sum([]) == 0.0
    assert math.isnan(rmath.r_sum([1.0, math.nan]))
    assert isinstance(rmath.r_sum([1.0]), np.float64)
    x = np.array([1e16, 1.0, -1e16, 1.0])
    assert rmath.r_sum(x) in (1.0, 2.0)  # 2 with an extended accumulator, 1 without


def test_r_prod_multiplies_in_order():
    assert rmath.r_prod([2.0, 3.0, 0.5]) == 3.0
    assert rmath.r_prod([]) == 1.0
    assert rmath.r_prod(np.array([10.0, 9.0, 8.0, 7.0])) == 5040.0


def test_r_pow_follows_r():
    assert rmath.r_pow(3.0, 2) == 9.0
    assert rmath.r_pow(2.0, 10) == 1024.0
    assert rmath.r_pow(1.0, 5) == 1.0
    assert rmath.r_pow(0.5, 0) == 1.0
    assert rmath.r_pow(0.1, 3) == math.pow(0.1, 3)


def test_r_round_rounds_to_decimals():
    assert rmath.r_round(0.12344, 4) == 0.1234
    assert rmath.r_round(0.12346, 4) == 0.1235
    assert rmath.r_round(-0.12346, 4) == -0.1235
    assert rmath.r_round(2.5) == 2.0 and rmath.r_round(3.5) == 4.0
    assert rmath.r_round(0.0, 4) == 0.0
    assert rmath.r_round(1.0, 4) == 1.0
    assert rmath.r_round(3e-10, 4) == 0.0
    out = rmath.r_round([0.04995, math.nan, 0.05], 4)
    assert out[0] == 0.05 and math.isnan(out[1]) and out[2] == 0.05
    # round(0.15, 1) is 0.1 and round(0.25, 1) is 0.2 in R >= 4.0.0
    assert rmath.r_round(0.15, 1) == 0.1
    assert rmath.r_round(0.25, 1) == 0.2
    assert rmath.r_round(0.35, 1) == 0.3
    assert rmath.r_round(2.675, 2) == 2.67


def test_r_seq_keeps_the_ends():
    grid = rmath.r_seq(0.05, 0.10, 10)
    assert len(grid) == 10 and grid[0] == 0.05 and grid[-1] == 0.10
    assert np.allclose(np.diff(grid), 0.05 / 9)
    assert np.array_equal(rmath.r_seq(-1.0, 1.0, 2), [-1.0, 1.0])
    assert np.array_equal(rmath.r_seq(0.0, 1.0, 5), [0.0, 0.25, 0.5, 0.75, 1.0])


def test_upper_tails():
    assert rmath.pchisq_upper(2.0, 2) == pytest.approx(math.exp(-1.0), rel=1e-14)
    assert rmath.pchisq_upper(0.0, 5) == 1.0
    assert math.isnan(rmath.pchisq_upper(math.nan, 5))
    assert rmath.pf_upper(1.0, 1, 1) == pytest.approx(0.5, rel=1e-14)
    assert rmath.pf_upper(161.4476387975881, 1, 1) == pytest.approx(0.05, rel=1e-10)
    assert rmath.pf_upper(math.inf, 1, 9) == 0.0
    assert math.isnan(rmath.pf_upper(math.nan, 1, 9))
    assert rmath.pf_upper(10e-16, 1, 9) == pytest.approx(1.0, abs=1e-7)
    assert rmath.pnorm_upper(0.0) == 0.5
    assert rmath.pnorm_upper(rmath.QNORM_975) == pytest.approx(0.025, rel=1e-12)
    assert rmath.pnorm_upper(-math.inf) == 1.0
    assert math.isnan(rmath.pnorm_upper(math.nan))


@pytest.mark.against_r
def test_round_seq_and_tails_equal_r():
    code = ('set.seed(2); x <- c(runif(2000), runif(500) / 1000, (1:400) / 8000 + 5e-05);'
            'cat(sprintf("%.17g", round(x, 4)), sep = "\\n");'
            'cat(sprintf("%.17g", seq(-0.005, 0.0722222222222222, length = 15)), sep = "\\n");'
            'cat(sprintf("%.17g", qnorm(0.975)), "\\n");'
            'q <- c(0.3, 2, 9.5, 31); cat(sprintf("%.15g", c(pchisq(q, 9, lower.tail = FALSE),'
            'pf(q, 1, 14, lower.tail = FALSE), pnorm(q, lower.tail = FALSE))), sep = "\\n")')
    lines = run_r(code)
    from riskdiff import rng
    rng.set_seed(2)
    x = np.concatenate([rng.runif(2000), rng.runif(500) / 1000, np.arange(1, 401) / 8000 + 5e-05])
    assert np.array_equal(rmath.r_round(x, 4), np.array(lines[:2900], dtype=float))
    assert np.array_equal(rmath.r_seq(-0.005, 0.0722222222222222, 15),
                          np.array(lines[2900:2915], dtype=float))
    assert float(lines[2915]) == pytest.approx(rmath.QNORM_975, rel=1e-15)
    q = [0.3, 2, 9.5, 31]
    tails = ([rmath.pchisq_upper(v, 9) for v in q] + [rmath.pf_upper(v, 1, 14) for v in q]
             + [rmath.pnorm_upper(v) for v in q])
    assert np.allclose(tails, np.array(lines[2916:], dtype=float), rtol=1e-12, atol=0)
