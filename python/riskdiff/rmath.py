# -----------------------------------------------------------------------------
# File:    python/riskdiff/rmath.py
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328.
#          All figures and tables.
# Purpose: Base R functions the R code uses, with R's order of operations:
#          sum() and prod() (accumulated in order, in extended precision
#          where the platform has it), round(x, digits), seq(from, to,
#          length.out), the power operator, and the upper tails of the
#          chi-square, F and normal distributions.
# Inputs:  None.
# Outputs: None.
# Usage:   from riskdiff.rmath import r_sum, r_round, pchisq_upper
# Source:  R 4.6.1: src/main/summary.c (rsum, rprod), src/nmath/fround.c,
#          src/library/base/R/seq.R (seq.default), src/main/arithmetic.c
#          (R_pow).
# -----------------------------------------------------------------------------
import math

import numpy as np
from scipy import special

# qnorm(0.975) of R.
QNORM_975 = 1.9599639845400534


def r_sum(x):
    """`sum(x)`: the terms added in order in a long double accumulator.

    Parameters: x (array). Returns: numpy float (0 for an empty array).
    """
    x = np.asarray(x, dtype=np.longdouble).ravel()
    if x.size == 0:
        return np.float64(0.0)
    return np.float64(np.add.accumulate(x)[-1])


def r_prod(x):
    """`prod(x)`: the factors multiplied in order in a long double.

    Parameters: x (array). Returns: numpy float (1 for an empty array).
    """
    x = np.asarray(x, dtype=np.longdouble).ravel()
    if x.size == 0:
        return np.float64(1.0)
    return np.float64(np.multiply.accumulate(x)[-1])


def r_pow(x, y):
    """`x^y` for numbers: x * x when y is 2, else the C function pow().

    Parameters: x, y (numbers). Returns: float.
    """
    if x == 1.0 or y == 0.0:
        return 1.0
    if y == 2.0:
        return x * x
    return math.pow(x, y)


def r_round(x, digits=0):
    """`round(x, digits)` for digits >= 0: the nearer of the two neighbours
    with `digits` decimals, the even one when both are equally near.

    Parameters: x (number or array), digits (integer).
    Returns: numpy float or array; NaN stays NaN.
    """
    x = np.asarray(x, dtype=float)
    out = np.array(x, dtype=float, copy=True)
    flat = out.reshape(-1)
    for i, value in enumerate(flat):
        flat[i] = _round_one(float(value), int(digits))
    return out if out.ndim else np.float64(out)


def _round_one(x, dig):
    """`fround()` for one number."""
    if math.isnan(x) or math.isinf(x) or x == 0.0:
        return x
    if dig == 0:
        return float(np.rint(x))
    sign = 1.0
    if x < 0.0:
        sign, x = -1.0, -x
    log10_x = 0.301029995663981195213738894724 * (0.5 + math.frexp(x)[1] - 1)
    if log10_x + dig > 15:  # so many digits that no rounding is needed
        return sign * x
    pow10 = 10.0 ** dig
    x10 = x * pow10
    i10 = math.floor(x10)
    xd = i10 / pow10
    xu = math.ceil(x10) / pow10
    du = xu - x
    dd = x - xd
    return sign * (xu if du < dd or (i10 % 2 == 1 and du == dd) else xd)


def r_seq(start, stop, length):
    """`seq(start, stop, length.out = length)` for length >= 2.

    Parameters: start, stop (numbers), length (integer).
    Returns: float array: start, start + i * step, ..., stop.
    """
    if length == 2:
        return np.array([start, stop], dtype=float)
    step = (stop - start) / (length - 1)
    inner = start + np.arange(1, length - 1, dtype=float) * step
    return np.concatenate(([start], inner, [stop])).astype(float)


def pchisq_upper(q, df):
    """`pchisq(q, df, lower.tail = FALSE)`. Returns: float."""
    return float(special.chdtrc(df, q))


def pf_upper(q, df1, df2):
    """`pf(q, df1, df2, lower.tail = FALSE)`. Returns: float."""
    if math.isnan(q):
        return math.nan
    if math.isinf(q):
        return 0.0 if q > 0 else 1.0
    return float(special.fdtrc(df1, df2, q))


def pnorm_upper(z):
    """`pnorm(z, lower.tail = FALSE)`. Returns: float."""
    return float(special.ndtr(-z))
