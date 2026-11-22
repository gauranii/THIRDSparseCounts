# -----------------------------------------------------------------------------
# File:    python/riskdiff/moments.py
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328.
#          Table 6, Figures 1 to 3, Tables 7 to 15.
# Purpose: The pieces of the test of the paper (Tnew): unbiased estimators of
#          the powers of a binomial probability, the statistic T and the three
#          parts of its estimated variance.
# Inputs:  None.
# Outputs: None.
# Usage:   from riskdiff.moments import var_d; var_d(x1, x2, n1, n2)
# Source:  R/moments.R.
# -----------------------------------------------------------------------------
import numpy as np

from .rmath import r_pow, r_prod, r_sum


def pi_mom(pi_hat, n):
    """Unbiased estimators of pi, pi^2, pi^3 and pi^4.

    For x ~ Binomial(n, pi), x (x - 1) ... (x - l + 1) / (n (n - 1) ...
    (n - l + 1)) is unbiased for pi^l. When n < l the plain power of the
    proportion is used.

    Parameters: pi_hat (observed proportions x / n), n (sample sizes).
    Returns: array with one row per study and columns l = 1, ..., 4.
    """
    pi_hat = np.asarray(pi_hat, dtype=float)
    n = np.asarray(n, dtype=float)
    moments = np.empty((len(pi_hat), 4))
    for i in range(len(pi_hat)):
        for l in range(1, 5):
            j = np.arange(l, dtype=float)
            if n[i] >= l:
                moments[i, l - 1] = r_pow(n[i], l) / r_prod(n[i] - j) * r_prod(pi_hat[i] - j / n[i])
            else:
                moments[i, l - 1] = r_pow(pi_hat[i], l)
    return moments


def theta_lc(t, theta_hat, n, n_power, linear_comb=True):
    """Combination of the theta estimates of one study.

    Parameters: t (four coefficients, for (arm 1, theta), (arm 1, theta^2),
    (arm 2, theta), (arm 2, theta^2)), theta_hat (2 x 2 array of one study:
    rows arms, columns the estimates of theta = pi (1 - pi) and of theta^2),
    n (the sample sizes (n1, n1, n2, n2) of the study), n_power (power of the
    sample size each estimate is divided by), linear_comb (True: sum of
    coefficient times estimate / n^n_power; False: the product term
    t[0] theta_1 / n1 theta_2 / n2).
    Returns: numpy float.
    """
    t = np.asarray(t, dtype=float)
    n = np.asarray(n, dtype=float)
    theta = np.asarray(theta_hat, dtype=float).reshape(-1) / (n ** n_power)
    if linear_comb:
        return r_sum(t * theta)
    return t[0] * theta[0] * theta[2]


# Coefficients of (theta_1, theta_1^2, theta_2, theta_2^2) in the variance.
VARIANCE_COEFFICIENTS = np.array([[4.0, 0.0, 0.0, 0.0],
                                  [0.0, 2.0, 0.0, 2.0],
                                  [1.0, -6.0, 1.0, -6.0],
                                  [1.0, -4.0, 1.0, -4.0],
                                  [-2.0, 10.0, -2.0, 10.0],
                                  [1.0, -6.0, 1.0, -6.0]])


def var_d(x1, x2, n1, n2):
    """The statistic T of the paper and the parts of its estimated variance.

    Parameters: x1, x2 (events in arm 1 and arm 2 of each study), n1, n2
    (sample sizes of arm 1 and arm 2).
    Returns: dict: t_xi (weighted sum of squared deviations of the risk
    differences from their weighted mean, minus its null expectation) and d
    (array, one row per study, three columns: the parts of the variance
    estimate, which is their total).
    """
    x1, x2, n1, n2 = (np.asarray(v, dtype=float) for v in (x1, x2, n1, n2))
    k = len(n1)
    n_i = n1 + n2
    n = r_sum(n_i)
    d1 = (1 - n_i / n) * (n_i / (n1 - 1))
    d2 = (1 - n_i / n) * (n_i / (n2 - 1))

    p1 = x1 / n1
    p2 = x2 / n2
    xi_hat = p1 - p2
    xi_bar = r_sum(n_i * xi_hat) / n

    eta1 = pi_mom(p1, n1)
    eta2 = pi_mom(p2, n2)
    theta_hat = np.empty((k, 2, 2))
    theta_hat[:, 0, 0] = eta1[:, 0] - eta1[:, 1]
    theta_hat[:, 0, 1] = eta1[:, 1] - 2 * eta1[:, 2] + eta1[:, 3]
    theta_hat[:, 1, 0] = eta2[:, 0] - eta2[:, 1]
    theta_hat[:, 1, 1] = eta2[:, 1] - 2 * eta2[:, 2] + eta2[:, 3]

    var_xi_hat = theta_hat[:, 0, 0] / n1 + theta_hat[:, 1, 0] / n2
    t_xi = r_sum(n_i * (xi_hat - xi_bar) ** 2) - r_sum(n_i * (1 - n_i / n) * var_xi_hat)

    # u[i, :, m]: coefficients of study i in the m-th term of the variance.
    coef = VARIANCE_COEFFICIENTS
    u = np.empty((k, 4, 7))
    for m in range(3):
        for j in range(4):
            u[:, j, m] = coef[m, j] * (n_i ** 2)
    for m in range(3, 6):
        for j in range(2):
            u[:, j, m] = coef[m, j] * (d1 ** 2)
        for j in range(2, 4):
            u[:, j, m] = coef[m, j] * (d2 ** 2)
    for j in range(4):
        u[:, j, 6] = coef[5, j] * (-2 * n_i ** 2) * (1 - n_i / n)

    sizes = np.stack([n1, n1, n2, n2])
    d = np.empty((k, 3))
    for i in range(k):
        th = theta_hat[i]
        s = sizes[:, i]
        d[i, 0] = (theta_lc(u[i, :, 0], th, s, 1, linear_comb=False)
                   + theta_lc(u[i, :, 1], th, s, 2) + theta_lc(u[i, :, 2], th, s, 3))
        d[i, 1] = (theta_lc(u[i, :, 3], th, s, 1) + theta_lc(u[i, :, 4], th, s, 2)
                   + theta_lc(u[i, :, 5], th, s, 3))
        d[i, 2] = theta_lc(u[i, :, 6], th, s, 3)
    return {"t_xi": t_xi, "d": d}
