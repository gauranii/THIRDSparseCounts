# -----------------------------------------------------------------------------
# File:    tests/testthat/test-moments.R
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328.
# Purpose: Unit tests of R/moments.R: the moment estimators, the combination
#          of theta estimates and the parts of the statistic of the paper.
# Usage:   Rscript tests/testthat.R
# -----------------------------------------------------------------------------

test_that("pi_mom gives the unbiased estimators of the powers of pi", {
  m <- pi_mom(c(0.3, 0.5), c(10, 2))
  expect_equal(m[1, ], c(0.3, 1 / 15, 1 / 120, 0))   # x = 3 of n = 10
  expect_equal(m[2, ], c(0.5, 0, 0.5^3, 0.5^4))      # n = 2: plain powers from l = 3
  expect_equal(dim(pi_mom(numeric(0), numeric(0))), c(0, 4))
})

test_that("pi_mom is unbiased", {
  n <- 7
  p <- 0.3
  x <- 0:n
  moments <- pi_mom(x / n, rep(n, length(x)))
  expected <- colSums(moments * dbinom(x, n, p))
  expect_equal(expected, p^(1:4), tolerance = 1e-12)
})

test_that("theta_lc gives the linear combination and the product term", {
  theta <- matrix(c(0.1, 0.2, 0.3, 0.4), nrow = 2, byrow = TRUE)
  expect_equal(theta_lc(1:4, theta, c(2, 2, 4, 4), n_power = 1), 0.875)
  expect_equal(theta_lc(1:4, theta, c(2, 2, 4, 4), n_power = 2), 0.05 / 2 + 0.2 / 2 + 0.225 / 4 + 0.4 / 4)
  expect_equal(theta_lc(1:4, theta, c(2, 2, 4, 4), n_power = 1, linear_comb = FALSE), 0.00375)
})

test_that("var_d gives T and three variance parts per study", {
  x1 <- c(1, 2, 9); x2 <- c(2, 2, 2); n1 <- c(10, 12, 14); n2 <- c(11, 10, 15)
  parts <- var_d(x1, x2, n1, n2)
  n_i <- n1 + n2
  xi <- x1 / n1 - x2 / n2
  unbiased <- function(x, n) x / n - x * (x - 1) / (n * (n - 1))  # of pi (1 - pi)
  variance <- unbiased(x1, n1) / n1 + unbiased(x2, n2) / n2
  t_xi <- sum(n_i * (xi - sum(n_i * xi) / sum(n_i))^2) - sum(n_i * (1 - n_i / sum(n_i)) * variance)
  expect_equal(parts$t_xi, t_xi, tolerance = 1e-12)
  expect_equal(dim(parts$d), c(3, 3))
  expect_gt(sum(parts$d), 0)
})

test_that("var_d has expectation zero for T under equal risk differences", {
  n1 <- c(3, 4); n2 <- c(2, 5); p1 <- c(0.3, 0.6); p2 <- p1 - 0.1
  total <- 0
  for (a in 0:n1[1]) for (b in 0:n1[2]) for (c in 0:n2[1]) for (d in 0:n2[2]) {
    prob <- dbinom(a, n1[1], p1[1]) * dbinom(b, n1[2], p1[2]) *
      dbinom(c, n2[1], p2[1]) * dbinom(d, n2[2], p2[2])
    total <- total + prob * var_d(c(a, b), c(c, d), n1, n2)$t_xi
  }
  expect_equal(total, 0, tolerance = 1e-12)
})

test_that("var_d equals the original function bit for bit", {
  for (seed in 1:100) {
    t <- random_table(seed)
    old <- LEGACY$var.D(t$x1, t$x2, t$n1, t$n2)
    new <- var_d(t$x1, t$x2, t$n1, t$n2)
    expect_identical(new$t_xi, old$T.xi)
    expect_identical(new$d, old$D)
    expect_identical(pi_mom(t$x1 / t$n1, t$n1), LEGACY$pi.mom(t$x1 / t$n1, t$n1))
  }
})
