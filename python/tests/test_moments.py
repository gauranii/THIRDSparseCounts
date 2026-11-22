# -----------------------------------------------------------------------------
# File:    python/tests/test_moments.py
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328.
# Purpose: Unit tests of riskdiff/moments.py: the moment estimators, the
#          combination of theta estimates and the parts of the statistic of
#          the paper.
# Usage:   python -m pytest python/tests
# -----------------------------------------------------------------------------
import itertools

import numpy as np
import pytest
from conftest import random_table, run_r
from scipy.stats import binom

from riskdiff.moments import VARIANCE_COEFFICIENTS, pi_mom, theta_lc, var_d


def test_pi_mom_gives_the_unbiased_estimators():
    m = pi_mom([0.3, 0.5], [10, 2])
    assert np.allclose(m[0], [0.3, 1 / 15, 1 / 120, 0], atol=1e-15)   # x = 3 of n = 10
    assert np.allclose(m[1], [0.5, 0, 0.5 ** 3, 0.5 ** 4], atol=1e-15)  # n = 2: plain powers from l = 3
    assert pi_mom([], []).shape == (0, 4)


def test_pi_mom_is_unbiased():
    n, p = 7, 0.3
    x = np.arange(n + 1)
    moments = pi_mom(x / n, np.full(n + 1, n))
    expected = (moments * binom.pmf(x, n, p)[:, None]).sum(axis=0)
    assert np.allclose(expected, p ** np.arange(1, 5), atol=1e-12)


def test_theta_lc_gives_the_combination_and_the_product_term():
    theta = np.array([[0.1, 0.2], [0.3, 0.4]])
    assert theta_lc([1, 2, 3, 4], theta, [2, 2, 4, 4], 1) == pytest.approx(0.875)
    assert theta_lc([1, 2, 3, 4], theta, [2, 2, 4, 4], 2) == pytest.approx(
        0.05 / 2 + 0.2 / 2 + 0.225 / 4 + 0.4 / 4)
    assert theta_lc([1, 2, 3, 4], theta, [2, 2, 4, 4], 1, linear_comb=False) == pytest.approx(0.00375)


def test_variance_coefficients_shape():
    assert VARIANCE_COEFFICIENTS.shape == (6, 4)


def test_var_d_gives_t_and_three_parts_per_study():
    x1, x2 = np.array([1.0, 2, 9]), np.array([2.0, 2, 2])
    n1, n2 = np.array([10.0, 12, 14]), np.array([11.0, 10, 15])
    parts = var_d(x1, x2, n1, n2)
    n_i = n1 + n2
    xi = x1 / n1 - x2 / n2

    def unbiased(x, n):  # of pi (1 - pi)
        return x / n - x * (x - 1) / (n * (n - 1))

    variance = unbiased(x1, n1) / n1 + unbiased(x2, n2) / n2
    t_xi = (np.sum(n_i * (xi - np.sum(n_i * xi) / n_i.sum()) ** 2)
            - np.sum(n_i * (1 - n_i / n_i.sum()) * variance))
    assert parts["t_xi"] == pytest.approx(t_xi, abs=1e-12)
    assert parts["d"].shape == (3, 3)
    assert parts["d"].sum() > 0


def test_var_d_has_expectation_zero_under_equal_risk_differences():
    n1, n2 = [3, 4], [2, 5]
    p1 = np.array([0.3, 0.6])
    p2 = p1 - 0.1
    total = 0.0
    for a, b, c, d in itertools.product(range(4), range(5), range(3), range(6)):
        prob = (binom.pmf(a, 3, p1[0]) * binom.pmf(b, 4, p1[1]) * binom.pmf(c, 2, p2[0])
                * binom.pmf(d, 5, p2[1]))
        total += prob * var_d([a, b], [c, d], n1, n2)["t_xi"]
    assert total == pytest.approx(0, abs=1e-12)


@pytest.mark.against_r
def test_var_d_equals_r():
    x1, x2, n1, n2 = random_table(7)
    vec = lambda v: "c(" + ",".join("%.17g" % a for a in v) + ")"  # noqa: E731
    code = (f'source("R/setup.R"); v <- var_d({vec(x1)}, {vec(x2)}, {vec(n1)}, {vec(n2)});'
            'cat(sprintf("%.17g", c(v$t_xi, v$d)), sep = "\\n")')
    values = np.array(run_r(code), dtype=float)
    parts = var_d(x1, x2, n1, n2)
    assert parts["t_xi"] == pytest.approx(values[0], rel=1e-13)
    assert np.allclose(parts["d"].T.reshape(-1), values[1:], rtol=1e-12, atol=0)
