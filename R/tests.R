# -----------------------------------------------------------------------------
# File:    R/tests.R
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
#          and `p_values()`, the eight p-values rounded as the simulations
#          count them.
# Inputs:  None.
# Outputs: None.
# Usage:   source("R/setup.R"); p_values(x1, x2, n1, n2)
# Source:  size_fcns.R (2018-05-15): QWLS, ZWLS, ZLWLS, ZV, ZR, ZK, Zhang,
#          Tnew, p.values.
# -----------------------------------------------------------------------------

TEST_NAMES <- c("QWLS", "ZWLS", "ZLWLS", "ZWLSR", "ZV", "ZK", "Qs", "Tnew")

# Value of a squared statistic whose root is negative (ZWLS, ZV).
SQUARE_FLOOR <- 10e-16

#' Risk differences and their estimated variances.
#'
#' @param x1,x2 Events in arm 1 and arm 2 of each study.
#' @param n1,n2 Sample sizes of arm 1 and arm 2.
#' @return List: `theta1`, `theta2` (p (1 - p) of each arm), `y` (risk
#'   differences), `w` (variances theta1 / (n1 - 1) + theta2 / (n2 - 1)).
risk_differences <- function(x1, x2, n1, n2) {
  p1 <- x1 / n1
  p2 <- x2 / n2
  theta1 <- p1 * (1 - p1)
  theta2 <- p2 * (1 - p2)
  list(theta1 = theta1, theta2 = theta2, y = p1 - p2,
       w = theta1 / (n1 - 1) + theta2 / (n2 - 1))
}

#' Upper tail probability, or NA when there are no degrees of freedom.
#'
#' @param tail Function of the degrees of freedom that returns the p-value.
#' @param df Degrees of freedom.
#' @return The p-value if `df > 0`, else NA.
p_if_df <- function(tail, df) if (df > 0) tail(df) else NA_real_

#' Weighted least squares Q test.
#'
#' Studies with zero estimated variance are left out and the degrees of
#' freedom reduced.
#'
#' @inheritParams risk_differences
#' @return List: `statistic` (Q), `df`, `p_value` (chi-square; NA if df <= 0),
#'   `terms` (the summands of Q).
qwls <- function(x1, x2, n1, n2) {
  d <- risk_differences(x1, x2, n1, n2)
  keep <- which(d$w != 0)
  y <- d$y[keep]
  w <- d$w[keep]
  tau <- sum(y / w) / sum(1 / w)
  terms <- ((y - tau)^2) / w
  q <- sum(terms)
  df <- length(w) - 1
  list(statistic = q, df = df,
       p_value = p_if_df(function(v) pchisq(q, v, lower.tail = FALSE), df),
       terms = terms)
}

#' Square of a statistic, set to a small positive number when it is negative.
#'
#' @param z Statistic.
#' @return `z^2`, 10e-16 if `z < 0`, NA if `z` is NA.
floored_square <- function(z) {
  if (is.na(z)) return(NA_real_)
  if (z < 0) SQUARE_FLOOR else z * z
}

#' Squared normalised Q test.
#'
#' @param q Result of `qwls()`.
#' @return List: `statistic`, `p_value` (F with 1 and df; NA if the statistic
#'   is NA or df <= 0).
zwls <- function(q) {
  z <- (q$statistic - q$df) / sqrt(2 * q$df)
  zsq <- floored_square(z)
  if (is.na(zsq)) return(list(statistic = NA_real_, p_value = NA_real_))
  list(statistic = zsq,
       p_value = p_if_df(function(v) pf(zsq, 1, v, lower.tail = FALSE), q$df))
}

#' Log-transformed Q test of Lui and Kelly.
#'
#' @param q Result of `qwls()`.
#' @return List: `statistic`, `p_value` (upper tail of the standard normal).
zlwls <- function(q) {
  z <- (0.5 * log(q$statistic / q$df) + 1 / (2 * q$df)) / sqrt(1 / (2 * q$df))
  list(statistic = z, p_value = pnorm(z, lower.tail = FALSE))
}

#' Q test with a robust variance.
#'
#' @inheritParams risk_differences
#' @return List: `statistic`, `df`, `p_value` (F with 1 and df; NA if df <= 0).
zwlsr <- function(x1, x2, n1, n2) {
  q <- qwls(x1, x2, n1, n2)
  r <- sum((q$terms - 1) * (q$terms - 1))
  ts <- (q$statistic - q$df) * (q$statistic - q$df) / r
  list(statistic = ts, df = q$df,
       p_value = p_if_df(function(v) pf(ts, 1, v, lower.tail = FALSE), q$df))
}

#' Test of Lipsitz et al. with variance weights.
#'
#' Studies with zero estimated variance are left out and the degrees of
#' freedom reduced.
#'
#' @inheritParams risk_differences
#' @return List: `statistic`, `df`, `p_value` (F with 1 and df; NA if the
#'   statistic is NA or df <= 0).
zv <- function(x1, x2, n1, n2) {
  d <- risk_differences(x1, x2, n1, n2)
  var1 <- (d$theta1 * (1 + 3 * d$theta1 * (n1 - 2))) / (n1^3)
  var2 <- (d$theta2 * (1 + 3 * d$theta2 * (n2 - 2))) / (n2^3)
  var3 <- (6 * d$theta1 * d$theta2) / (n1 * n2)
  var4 <- ((d$theta1 / n1) + (d$theta2 / n2))^2
  a <- var1 + var2 + var3 - var4

  keep <- which(d$w != 0)
  y <- d$y[keep]
  w <- d$w[keep]
  a <- a[keep]
  tau <- sum(y / w) / sum(1 / w)
  z_i <- ((y - tau)^2 - w) / a
  zsq_i <- ((y - tau)^2 - w)^2 / (a * a)
  z <- sum(z_i) / sqrt(sum(zsq_i))
  df <- length(w) - 1
  zsq <- floored_square(z)
  if (is.na(zsq)) return(list(statistic = NA_real_, df = df, p_value = NA_real_))
  list(statistic = zsq, df = df,
       p_value = p_if_df(function(v) pf(zsq, 1, v, lower.tail = FALSE), df))
}

#' Test of Lipsitz et al. with sample-size weights.
#'
#' @inheritParams risk_differences
#' @return List: `statistic`, `df`, `p_value` (F with 1 and df; NA if df <= 0).
zk <- function(x1, x2, n1, n2) {
  d <- risk_differences(x1, x2, n1, n2)
  a <- (1 / n1 + 1 / n2) * (1 / n1 + 1 / n2)
  b <- 1 / n1 + 1 / n2
  tau <- sum(d$y / b) / sum(1 / b)
  q_i <- ((d$y - tau)^2 - d$w) / a
  r_i <- ((d$y - tau)^2 - d$w)^2 / (a * a)
  z <- sum(q_i) / sqrt(sum(r_i))
  ts <- z * z
  df <- length(d$w) - 1
  list(statistic = ts, df = df,
       p_value = p_if_df(function(v) pf(ts, 1, v, lower.tail = FALSE), df))
}

#' Wilson score limits of a proportion (95%).
#'
#' @param x Events.
#' @param n Sample sizes.
#' @return List: `lower` (0 where `x` is 0) and `upper` (at most 1).
wilson_limits <- function(x, n) {
  p <- x / n
  zsq <- qnorm(0.975)^2
  c1 <- 1 + zsq / n
  c2 <- 2 * p + zsq / n
  c3 <- p^2
  lower <- (c2 - sqrt((c2^2) - 4 * c1 * c3)) / (2 * c1)
  upper <- (c2 + sqrt((c2^2) - 4 * c1 * c3)) / (2 * c1)
  list(lower = pmax(lower, 0) * as.numeric(x != 0), upper = pmin(upper, 1))
}

#' Q test of Zhang et al. with variances from Wilson score limits.
#'
#' Studies with zero variance are left out and the degrees of freedom reduced.
#'
#' @inheritParams risk_differences
#' @return List: `statistic` (Qs), `df`, `p_value` (chi-square; NA if df <= 0).
qs <- function(x1, x2, n1, n2) {
  l1 <- wilson_limits(x1, n1)
  l2 <- wilson_limits(x2, n2)
  delta <- l1$lower * (1 - l1$lower) / n1 + l2$upper * (1 - l2$upper) / n2
  epsilon <- l2$lower * (1 - l2$lower) / n2 + l1$upper * (1 - l1$upper) / n1
  a <- pmax(delta, epsilon)

  y <- x1 / n1 - x2 / n2
  keep <- which(a != 0)
  y <- y[keep]
  a <- a[keep]
  tau <- sum(y / a) / sum(1 / a)
  q <- sum(((y - tau)^2) / a)
  df <- length(a) - 1
  list(statistic = q, df = df,
       p_value = p_if_df(function(v) pchisq(q, v, lower.tail = FALSE), df))
}

#' The test of the paper.
#'
#' @inheritParams risk_differences
#' @return List: `statistic` (T divided by its estimated standard deviation),
#'   `p_value` (upper tail of the standard normal).
tnew <- function(x1, x2, n1, n2) {
  parts <- var_d(x1, x2, n1, n2)
  variance <- sum(parts$d[, 1]) + sum(parts$d[, 2]) + sum(parts$d[, 3])
  ts <- parts$t_xi / sqrt(variance)
  list(statistic = ts, p_value = pnorm(ts, lower.tail = FALSE))
}

#' Results of the eight tests.
#'
#' @inheritParams risk_differences
#' @return Named list (`TEST_NAMES`) of the lists the test functions return.
test_results <- function(x1, x2, n1, n2) {
  suppressWarnings({
    q <- qwls(x1, x2, n1, n2)
    list(QWLS = q, ZWLS = zwls(q), ZLWLS = zlwls(q), ZWLSR = zwlsr(x1, x2, n1, n2),
         ZV = zv(x1, x2, n1, n2), ZK = zk(x1, x2, n1, n2), Qs = qs(x1, x2, n1, n2),
         Tnew = tnew(x1, x2, n1, n2))
  })
}

#' Statistics and p-values of the eight tests.
#'
#' @inheritParams risk_differences
#' @return Data frame with one row per test: `test`, `statistic`, `p_value`.
all_tests <- function(x1, x2, n1, n2) {
  results <- test_results(x1, x2, n1, n2)
  data.frame(test = TEST_NAMES,
             statistic = vapply(results, function(r) r$statistic, 0),
             p_value = vapply(results, function(r) r$p_value, 0),
             row.names = NULL)
}

#' The eight p-values, rounded to four decimals.
#'
#' A test without a p-value (no degrees of freedom left, or a statistic that
#' cannot be computed) gives NA.
#'
#' @inheritParams risk_differences
#' @return Named numeric vector in the order of `TEST_NAMES`.
p_values <- function(x1, x2, n1, n2) {
  results <- test_results(x1, x2, n1, n2)
  round(vapply(results, function(r) r$p_value, 0), 4)
}
