# -----------------------------------------------------------------------------
# File:    python/riskdiff/tests.py
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328.
#          Table 6, Figures 1 to 3, Tables 7 to 15.
# Purpose: The eight tests of H0: pi_1i - pi_2i is the same in all k studies,
#          for k two-arm studies with x_1i events of n_1i and x_2i of n_2i:
#            QWLS   weighted least squares Q (chi-square, k - 1 df)
#            ZWLS   squared normalised QWLS (F, 1 and k - 1 df)
#            ZLWLS  log-transformed QWLS of Lui and Kelly (normal)
#            ZWLSR  QWLS with a robust variance (Lipsitz et al. 1998)
#            ZV     Lipsitz et al. (1998), variance weights
#            ZK     Lipsitz et al. (1998), sample-size weights
#            Qs     Zhang et al. (2009), Wilson score bounds
#            Tnew   the test of the paper
#          and p_values(), the eight p-values rounded as the simulations
#          count them. A missing value (NA in R) is NaN.
# Inputs:  None.
# Outputs: None.
# Usage:   from riskdiff.tests import p_values; p_values(x1, x2, n1, n2)
# Source:  R/tests.R.
# -----------------------------------------------------------------------------
import math

import numpy as np
import pandas as pd

from .moments import var_d
from .rmath import QNORM_975, pchisq_upper, pf_upper, pnorm_upper, r_round, r_sum

TEST_NAMES = ["QWLS", "ZWLS", "ZLWLS", "ZWLSR", "ZV", "ZK", "Qs", "Tnew"]

# Value of a squared statistic whose root is negative (ZWLS, ZV).
SQUARE_FLOOR = 10e-16

NA = math.nan


def _arrays(*values):
    """The arguments as float arrays."""
    return tuple(np.asarray(v, dtype=float) for v in values)


def risk_differences(x1, x2, n1, n2):
    """Risk differences and their estimated variances.

    Parameters: x1, x2 (events in arm 1 and arm 2 of each study), n1, n2
    (sample sizes of arm 1 and arm 2).
    Returns: dict: theta1, theta2 (p (1 - p) of each arm), y (risk
    differences), w (variances theta1 / (n1 - 1) + theta2 / (n2 - 1)).
    """
    x1, x2, n1, n2 = _arrays(x1, x2, n1, n2)
    p1 = x1 / n1
    p2 = x2 / n2
    theta1 = p1 * (1 - p1)
    theta2 = p2 * (1 - p2)
    return {"theta1": theta1, "theta2": theta2, "y": p1 - p2,
            "w": theta1 / (n1 - 1) + theta2 / (n2 - 1)}


def p_if_df(tail, df):
    """Upper tail probability, or NaN when there are no degrees of freedom.

    Parameters: tail (function of the degrees of freedom that returns the
    p-value), df (degrees of freedom).
    Returns: the p-value if df > 0, else NaN.
    """
    return tail(df) if df > 0 else NA


def qwls(x1, x2, n1, n2):
    """Weighted least squares Q test.

    Studies with zero estimated variance are left out and the degrees of
    freedom reduced.

    Parameters: as `risk_differences()`.
    Returns: dict: statistic (Q), df, p_value (chi-square; NaN if df <= 0),
    terms (the summands of Q).
    """
    d = risk_differences(x1, x2, n1, n2)
    keep = d["w"] != 0
    y = d["y"][keep]
    w = d["w"][keep]
    with np.errstate(all="ignore"):
        tau = r_sum(y / w) / r_sum(1 / w)
        terms = ((y - tau) ** 2) / w
    q = r_sum(terms)
    df = len(w) - 1
    return {"statistic": q, "df": df, "p_value": p_if_df(lambda v: pchisq_upper(q, v), df),
            "terms": terms}


def floored_square(z):
    """Square of a statistic, set to a small positive number when it is
    negative.

    Parameters: z (statistic). Returns: z^2, 10e-16 if z < 0, NaN if z is NaN.
    """
    if math.isnan(z):
        return NA
    return SQUARE_FLOOR if z < 0 else z * z


def zwls(q):
    """Squared normalised Q test.

    Parameters: q (result of `qwls()`).
    Returns: dict: statistic, p_value (F with 1 and df; NaN if the statistic
    is NaN or df <= 0).
    """
    df = np.float64(q["df"])
    with np.errstate(all="ignore"):
        z = (q["statistic"] - df) / np.sqrt(2 * df)
    zsq = floored_square(z)
    if math.isnan(zsq):
        return {"statistic": NA, "p_value": NA}
    return {"statistic": zsq, "p_value": p_if_df(lambda v: pf_upper(zsq, 1, v), q["df"])}


def zlwls(q):
    """Log-transformed Q test of Lui and Kelly.

    Parameters: q (result of `qwls()`).
    Returns: dict: statistic, p_value (upper tail of the standard normal).
    """
    df = np.float64(q["df"])
    with np.errstate(all="ignore"):
        z = (0.5 * np.log(q["statistic"] / df) + 1 / (2 * df)) / np.sqrt(1 / (2 * df))
    return {"statistic": z, "p_value": pnorm_upper(z)}


def zwlsr(x1, x2, n1, n2):
    """Q test with a robust variance.

    Parameters: as `risk_differences()`.
    Returns: dict: statistic, df, p_value (F with 1 and df; NaN if df <= 0).
    """
    q = qwls(x1, x2, n1, n2)
    r = r_sum((q["terms"] - 1) * (q["terms"] - 1))
    with np.errstate(all="ignore"):
        ts = (q["statistic"] - q["df"]) * (q["statistic"] - q["df"]) / r
    return {"statistic": ts, "df": q["df"],
            "p_value": p_if_df(lambda v: pf_upper(ts, 1, v), q["df"])}


def zv(x1, x2, n1, n2):
    """Test of Lipsitz et al. with variance weights.

    Studies with zero estimated variance are left out and the degrees of
    freedom reduced.

    Parameters: as `risk_differences()`.
    Returns: dict: statistic, df, p_value (F with 1 and df; NaN if the
    statistic is NaN or df <= 0).
    """
    x1, x2, n1, n2 = _arrays(x1, x2, n1, n2)
    d = risk_differences(x1, x2, n1, n2)
    var1 = (d["theta1"] * (1 + 3 * d["theta1"] * (n1 - 2))) / (n1 ** 3)
    var2 = (d["theta2"] * (1 + 3 * d["theta2"] * (n2 - 2))) / (n2 ** 3)
    var3 = (6 * d["theta1"] * d["theta2"]) / (n1 * n2)
    var4 = ((d["theta1"] / n1) + (d["theta2"] / n2)) ** 2
    a = var1 + var2 + var3 - var4

    keep = d["w"] != 0
    y = d["y"][keep]
    w = d["w"][keep]
    a = a[keep]
    with np.errstate(all="ignore"):
        tau = r_sum(y / w) / r_sum(1 / w)
        z_i = ((y - tau) ** 2 - w) / a
        zsq_i = ((y - tau) ** 2 - w) ** 2 / (a * a)
        z = r_sum(z_i) / np.sqrt(r_sum(zsq_i))
    df = len(w) - 1
    zsq = floored_square(z)
    if math.isnan(zsq):
        return {"statistic": NA, "df": df, "p_value": NA}
    return {"statistic": zsq, "df": df, "p_value": p_if_df(lambda v: pf_upper(zsq, 1, v), df)}


def zk(x1, x2, n1, n2):
    """Test of Lipsitz et al. with sample-size weights.

    Parameters: as `risk_differences()`.
    Returns: dict: statistic, df, p_value (F with 1 and df; NaN if df <= 0).
    """
    x1, x2, n1, n2 = _arrays(x1, x2, n1, n2)
    d = risk_differences(x1, x2, n1, n2)
    a = (1 / n1 + 1 / n2) * (1 / n1 + 1 / n2)
    b = 1 / n1 + 1 / n2
    with np.errstate(all="ignore"):
        tau = r_sum(d["y"] / b) / r_sum(1 / b)
        q_i = ((d["y"] - tau) ** 2 - d["w"]) / a
        r_i = ((d["y"] - tau) ** 2 - d["w"]) ** 2 / (a * a)
        z = r_sum(q_i) / np.sqrt(r_sum(r_i))
    ts = z * z
    df = len(d["w"]) - 1
    return {"statistic": ts, "df": df, "p_value": p_if_df(lambda v: pf_upper(ts, 1, v), df)}


def wilson_limits(x, n):
    """Wilson score limits of a proportion (95%).

    Parameters: x (events), n (sample sizes).
    Returns: dict: lower (0 where x is 0) and upper (at most 1).
    """
    x, n = _arrays(x, n)
    p = x / n
    zsq = QNORM_975 * QNORM_975
    c1 = 1 + zsq / n
    c2 = 2 * p + zsq / n
    c3 = p ** 2
    lower = (c2 - np.sqrt((c2 ** 2) - 4 * c1 * c3)) / (2 * c1)
    upper = (c2 + np.sqrt((c2 ** 2) - 4 * c1 * c3)) / (2 * c1)
    return {"lower": np.maximum(lower, 0) * (x != 0), "upper": np.minimum(upper, 1)}


def qs(x1, x2, n1, n2):
    """Q test of Zhang et al. with variances from Wilson score limits.

    Studies with zero variance are left out and the degrees of freedom
    reduced.

    Parameters: as `risk_differences()`.
    Returns: dict: statistic (Qs), df, p_value (chi-square; NaN if df <= 0).
    """
    x1, x2, n1, n2 = _arrays(x1, x2, n1, n2)
    l1 = wilson_limits(x1, n1)
    l2 = wilson_limits(x2, n2)
    delta = l1["lower"] * (1 - l1["lower"]) / n1 + l2["upper"] * (1 - l2["upper"]) / n2
    epsilon = l2["lower"] * (1 - l2["lower"]) / n2 + l1["upper"] * (1 - l1["upper"]) / n1
    a = np.maximum(delta, epsilon)

    y = x1 / n1 - x2 / n2
    keep = a != 0
    y = y[keep]
    a = a[keep]
    with np.errstate(all="ignore"):
        tau = r_sum(y / a) / r_sum(1 / a)
        q = r_sum(((y - tau) ** 2) / a)
    df = len(a) - 1
    return {"statistic": q, "df": df, "p_value": p_if_df(lambda v: pchisq_upper(q, v), df)}


def tnew(x1, x2, n1, n2):
    """The test of the paper.

    Parameters: as `risk_differences()`.
    Returns: dict: statistic (T divided by its estimated standard
    deviation), p_value (upper tail of the standard normal).
    """
    parts = var_d(x1, x2, n1, n2)
    d = parts["d"]
    variance = r_sum(d[:, 0]) + r_sum(d[:, 1]) + r_sum(d[:, 2])
    with np.errstate(all="ignore"):
        ts = parts["t_xi"] / np.sqrt(variance)
    return {"statistic": ts, "p_value": pnorm_upper(ts)}


def test_results(x1, x2, n1, n2):
    """Results of the eight tests.

    Parameters: as `risk_differences()`.
    Returns: dict (TEST_NAMES) of the dicts the test functions return.
    """
    q = qwls(x1, x2, n1, n2)
    return {"QWLS": q, "ZWLS": zwls(q), "ZLWLS": zlwls(q), "ZWLSR": zwlsr(x1, x2, n1, n2),
            "ZV": zv(x1, x2, n1, n2), "ZK": zk(x1, x2, n1, n2), "Qs": qs(x1, x2, n1, n2),
            "Tnew": tnew(x1, x2, n1, n2)}


test_results.__test__ = False  # not a pytest test


def all_tests(x1, x2, n1, n2):
    """Statistics and p-values of the eight tests.

    Parameters: as `risk_differences()`.
    Returns: data frame with one row per test: test, statistic, p_value.
    """
    results = test_results(x1, x2, n1, n2)
    return pd.DataFrame({"test": TEST_NAMES,
                         "statistic": [float(results[t]["statistic"]) for t in TEST_NAMES],
                         "p_value": [float(results[t]["p_value"]) for t in TEST_NAMES]})


def p_values(x1, x2, n1, n2):
    """The eight p-values, rounded to four decimals.

    A test without a p-value (no degrees of freedom left, or a statistic
    that cannot be computed) gives NaN.

    Parameters: as `risk_differences()`.
    Returns: float array in the order of TEST_NAMES.
    """
    results = test_results(x1, x2, n1, n2)
    return r_round([results[t]["p_value"] for t in TEST_NAMES], 4)
