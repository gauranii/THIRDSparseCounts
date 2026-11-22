# -----------------------------------------------------------------------------
# File:    python/tests/test_rng.py
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328.
# Purpose: Unit tests of riskdiff/rng.py: the stream of R's random numbers,
#          runif() and rbinom(), with values printed by R 4.6.1 and, with
#          the marker against_r, long streams compared with R.
# Usage:   python -m pytest python/tests
# -----------------------------------------------------------------------------
import numpy as np
import pytest
from conftest import run_r

from riskdiff import rng

R_SMALL = [1, 8, 0, 16, 0, 12, 1, 13]
R_LARGE = [2542, 2571, 2626, 2581]


def test_set_seed_restarts_the_stream():
    rng.set_seed(8791)
    first = rng.runif(5)
    rng.set_seed(8791)
    assert np.array_equal(first, rng.runif(5))
    rng.set_seed(8792)
    assert not np.array_equal(first, rng.runif(5))


def test_runif_gives_the_numbers_of_r():
    # set.seed(1); runif(3)
    rng.set_seed(1)
    assert np.allclose(rng.runif(3), [0.2655086631421, 0.3721238996368, 0.5728533633519],
                       rtol=0, atol=1e-12)
    rng.set_seed(1)
    scaled = rng.runif(3, 2.0, 4.0)
    assert np.allclose(scaled, 2 + 2 * np.array([0.2655086631421, 0.3721238996368,
                                                 0.5728533633519]), rtol=0, atol=1e-11)
    assert np.array_equal(rng.runif(2, 3.0, 3.0), [3.0, 3.0])


def test_muladd_rounds_once():
    from numba import njit

    @njit
    def fused(a, b, c):
        return rng.muladd(a, b, c)

    a = 1.0 + 2.0 ** -30
    assert fused(a, a, -1.0) == 2.0 ** -29 + 2.0 ** -60  # a * a + c loses the last term
    assert a * a - 1.0 == 2.0 ** -29


def test_pow_di_is_repeated_squaring():
    assert rng._pow_di(2.0, 10) == 1024.0
    assert rng._pow_di(0.99, 0) == 1.0
    assert rng._pow_di(0.99, 1) == 0.99
    assert abs(rng._pow_di(0.99, 137) - 0.99 ** 137) < 1e-15


def test_rbinom_edge_cases_use_no_random_number():
    rng.set_seed(3)
    assert np.array_equal(rng.rbinom(3, [0, 10, 10], [0.5, 0.0, 1.0]), [0, 0, 10])
    after = rng.runif(1)
    rng.set_seed(3)
    assert np.array_equal(after, rng.runif(1))


def test_rbinom_gives_the_numbers_of_r():
    # set.seed(8791); rbinom(8, c(20, 1280), 0.01); rbinom(4, 12800, 0.2)
    rng.set_seed(8791)
    small = rng.rbinom(8, [20, 1280], 0.01)
    large = rng.rbinom(4, 12800, 0.2)
    assert np.array_equal(small, R_SMALL)
    assert np.array_equal(large, R_LARGE)


def test_rbinom_has_the_binomial_mean_and_variance():
    rng.set_seed(11)
    for n, p in [(40, 0.05), (5000, 0.2), (300, 0.7)]:
        x = rng.rbinom(20000, n, p)
        assert x.min() >= 0 and x.max() <= n
        assert abs(x.mean() - n * p) < 5 * np.sqrt(n * p * (1 - p) / 20000)
        assert abs(x.var() / (n * p * (1 - p)) - 1) < 0.05


def test_rbinom_rejects_wrong_arguments():
    with pytest.raises(ValueError):
        rng.rbinom(1, 2.5, 0.1)
    with pytest.raises(ValueError):
        rng.rbinom(1, 10, 1.5)
    with pytest.raises(ValueError):
        rng.rbinom(1, 10, np.nan)


@pytest.mark.against_r
def test_runif_equals_r_bit_for_bit():
    lines = run_r('set.seed(8791); cat(sprintf("%.17g", runif(5000, 0.001, 0.05)), sep = "\\n")')
    rng.set_seed(8791)
    assert np.array_equal(rng.runif(5000, 0.001, 0.05), np.array(lines, dtype=float))


@pytest.mark.against_r
def test_rbinom_equals_r_over_both_algorithms():
    code = ('set.seed(3); n <- rep(c(1, 5, 20, 137, 1280, 12800, 48000, 2e6), each = 20000);'
            'p <- rep(c(0.003, 0.01, 0.049, 0.2, 0.4, 0.7, 0.97, 0.0001), 20000);'
            'cat(rbinom(length(n), n, p), sep = "\\n"); cat(sprintf("%.17g\\n", runif(1)))')
    lines = run_r(code)
    rng.set_seed(3)
    n = np.repeat([1, 5, 20, 137, 1280, 12800, 48000, 2e6], 20000)
    p = np.tile([0.003, 0.01, 0.049, 0.2, 0.4, 0.7, 0.97, 0.0001], 20000)
    assert np.array_equal(rng.rbinom(len(n), n, p), np.array(lines[:-1], dtype=float))
    assert rng.runif(1)[0] == float(lines[-1])  # the same number of uniforms was used
