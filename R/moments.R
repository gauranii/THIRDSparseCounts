# -----------------------------------------------------------------------------
# File:    R/moments.R
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328.
#          Table 6, Figures 1 to 3, Tables 7 to 15.
# Purpose: The pieces of the test of the paper (Tnew): unbiased estimators of
#          the powers of a binomial probability, the statistic T and the three
#          parts of its estimated variance.
# Inputs:  None.
# Outputs: None.
# Usage:   source("R/setup.R"); var_d(x1, x2, n1, n2)
# Source:  size_fcns.R (2018-05-15): pi.mom, theta.lc, var.D.
# -----------------------------------------------------------------------------

#' Unbiased estimators of pi, pi^2, pi^3 and pi^4.
#'
#' For x ~ Binomial(n, pi), x (x - 1) ... (x - l + 1) / (n (n - 1) ...
#' (n - l + 1)) is unbiased for pi^l. When n < l the plain power of the
#' proportion is used.
#'
#' @param pi_hat Observed proportions x / n.
#' @param n Sample sizes.
#' @return Matrix with one row per study and columns l = 1, ..., 4.
pi_mom <- function(pi_hat, n) {
  moments <- matrix(nrow = length(pi_hat), ncol = 4)
  for (i in seq_along(pi_hat)) {
    for (l in 1:4) {
      j <- 0:(l - 1)
      moments[i, l] <- if (n[i] >= l) {
        n[i]^l / prod(n[i] - j) * prod(pi_hat[i] - j / n[i])
      } else {
        pi_hat[i]^l
      }
    }
  }
  moments
}

#' Combination of the theta estimates of one study.
#'
#' @param t Four coefficients, for (arm 1, theta), (arm 1, theta^2),
#'   (arm 2, theta), (arm 2, theta^2).
#' @param theta_hat 2 x 2 matrix of one study: rows arms, columns the
#'   estimates of theta = pi (1 - pi) and of theta^2.
#' @param n The sample sizes (n1, n1, n2, n2) of the study.
#' @param n_power Power of the sample size each estimate is divided by.
#' @param linear_comb TRUE: sum of coefficient times estimate / n^n_power;
#'   FALSE: the product term t[1] theta_1 / n1 theta_2 / n2.
#' @return Number.
theta_lc <- function(t, theta_hat, n, n_power, linear_comb = TRUE) {
  theta <- as.vector(t(theta_hat)) / (n^n_power)
  if (linear_comb) sum(t * theta) else t[1] * theta[1] * theta[3]
}

# Coefficients of (theta_1, theta_1^2, theta_2, theta_2^2) in the variance.
VARIANCE_COEFFICIENTS <- rbind(c(4, 0, 0, 0),
                               c(0, 2, 0, 2),
                               c(1, -6, 1, -6),
                               c(1, -4, 1, -4),
                               c(-2, 10, -2, 10),
                               c(1, -6, 1, -6))

#' The statistic T of the paper and the parts of its estimated variance.
#'
#' @param x1,x2 Events in arm 1 and arm 2 of each study.
#' @param n1,n2 Sample sizes of arm 1 and arm 2.
#' @return List: `t_xi` (weighted sum of squared deviations of the risk
#'   differences from their weighted mean, minus its null expectation) and
#'   `d` (matrix, one row per study, three columns: the parts of the
#'   variance estimate, which is their total).
var_d <- function(x1, x2, n1, n2) {
  k <- length(n1)
  n_i <- n1 + n2
  n <- sum(n_i)
  d1 <- (1 - n_i / sum(n_i)) * (n_i / (n1 - 1))
  d2 <- (1 - n_i / sum(n_i)) * (n_i / (n2 - 1))

  p1 <- x1 / n1
  p2 <- x2 / n2
  xi_hat <- p1 - p2
  xi_bar <- sum(n_i * xi_hat) / n

  eta1 <- pi_mom(p1, n1)
  eta2 <- pi_mom(p2, n2)
  theta_hat <- array(NA_real_, c(k, 2, 2))
  theta_hat[, 1, 1] <- eta1[, 1] - eta1[, 2]
  theta_hat[, 1, 2] <- eta1[, 2] - 2 * eta1[, 3] + eta1[, 4]
  theta_hat[, 2, 1] <- eta2[, 1] - eta2[, 2]
  theta_hat[, 2, 2] <- eta2[, 2] - 2 * eta2[, 3] + eta2[, 4]

  var_xi_hat <- theta_hat[, 1, 1] / n1 + theta_hat[, 2, 1] / n2
  t_xi <- sum(n_i * (xi_hat - xi_bar)^2) - sum(n_i * (1 - n_i / n) * var_xi_hat)

  # u[i, , m]: coefficients of study i in the m-th term of the variance.
  coef <- VARIANCE_COEFFICIENTS
  u <- array(NA_real_, c(k, 4, 7))
  for (m in 1:3) {
    for (j in 1:4) u[, j, m] <- coef[m, j] * (n_i^2)
  }
  for (m in 4:6) {
    for (j in 1:2) u[, j, m] <- coef[m, j] * (d1^2)
    for (j in 3:4) u[, j, m] <- coef[m, j] * (d2^2)
  }
  for (j in 1:4) u[, j, 7] <- coef[6, j] * (-2 * n_i^2) * (1 - n_i / sum(n_i))

  sizes <- rbind(n1, n1, n2, n2)
  d <- matrix(nrow = k, ncol = 3)
  for (i in seq_len(k)) {
    th <- theta_hat[i, , ]
    d[i, 1] <- theta_lc(u[i, , 1], th, sizes[, i], n_power = 1, linear_comb = FALSE) +
      theta_lc(u[i, , 2], th, sizes[, i], n_power = 2) +
      theta_lc(u[i, , 3], th, sizes[, i], n_power = 3)
    d[i, 2] <- theta_lc(u[i, , 4], th, sizes[, i], n_power = 1) +
      theta_lc(u[i, , 5], th, sizes[, i], n_power = 2) +
      theta_lc(u[i, , 6], th, sizes[, i], n_power = 3)
    d[i, 3] <- theta_lc(u[i, , 7], th, sizes[, i], n_power = 3)
  }
  list(t_xi = t_xi, d = d)
}
