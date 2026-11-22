# -----------------------------------------------------------------------------
# File:    tests/testthat/test-tests.R
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328.
# Purpose: Unit tests of R/tests.R: each test on tables with answers worked
#          out by hand, the edge cases of the original functions, and
#          equality with the original functions on 1000 random tables.
# Usage:   Rscript tests/testthat.R
# -----------------------------------------------------------------------------

test_that("risk_differences gives the differences and their variances", {
  d <- risk_differences(x1 = c(1, 2, 3), x2 = c(2, 2, 2), n1 = c(10, 10, 10), n2 = c(10, 10, 10))
  expect_equal(d$y, c(-0.1, 0, 0.1))
  expect_equal(d$theta1, c(0.09, 0.16, 0.21))
  expect_equal(d$theta2, rep(0.16, 3))
  expect_equal(d$w, c(0.25, 0.32, 0.37) / 9)
})

test_that("p_if_df returns NA without degrees of freedom", {
  expect_equal(p_if_df(function(v) v / 10, 3), 0.3)
  expect_true(is.na(p_if_df(function(v) 1, 0)))
  expect_true(is.na(p_if_df(function(v) 1, -1)))
})

test_that("qwls matches the hand computation on three studies", {
  q <- do.call(qwls, SMALL)
  expect_equal(q$statistic, 1710 / 2909, tolerance = 1e-13)
  expect_equal(q$df, 2)
  expect_equal(q$p_value, exp(-(1710 / 2909) / 2), tolerance = 1e-13)  # chi-square, 2 df
  expect_equal(sum(q$terms), q$statistic)
})

test_that("qwls is zero when all risk differences are equal", {
  q <- qwls(c(10, 20), c(5, 10), c(100, 200), c(100, 200))
  expect_equal(q$statistic, 0)
  expect_equal(q$p_value, 1)
})

test_that("qwls leaves out studies with zero variance", {
  q <- qwls(c(1, 2, 3, 0), c(2, 2, 2, 0), c(10, 10, 10, 50), c(10, 10, 10, 60))
  expect_equal(q$df, 2)
  expect_equal(q$statistic, 1710 / 2909, tolerance = 1e-13)
  none <- qwls(c(0, 0), c(0, 0), c(10, 10), c(10, 10))
  expect_equal(none$df, -1)
  expect_true(is.na(none$p_value))
})

test_that("floored_square squares, floors and keeps NA", {
  expect_equal(floored_square(2), 4)
  expect_equal(floored_square(-3), 10e-16)
  expect_equal(floored_square(0), 0)
  expect_true(is.na(floored_square(NA_real_)))
  expect_true(is.na(floored_square(NaN)))
})

test_that("zwls normalises Q and uses the F distribution", {
  z <- zwls(list(statistic = 6, df = 2))
  expect_equal(z$statistic, 4)                      # ((6 - 2) / 2)^2
  expect_equal(z$p_value, pf(4, 1, 2, lower.tail = FALSE))
  low <- zwls(list(statistic = 1, df = 2))          # Q below its mean
  expect_equal(low$statistic, 10e-16)
  expect_equal(low$p_value, 1, tolerance = 1e-6)
  none <- suppressWarnings(zwls(list(statistic = 0, df = -1)))
  expect_true(is.na(none$statistic) && is.na(none$p_value))
  expect_true(is.na(zwls(list(statistic = 0, df = 0))$p_value))
})

test_that("zlwls is the log transformation of Lui and Kelly", {
  z <- zlwls(list(statistic = 2, df = 2))
  expect_equal(z$statistic, 0.25 / 0.5)              # (0.5 log 1 + 1/4) / sqrt(1/4)
  expect_equal(z$p_value, pnorm(0.5, lower.tail = FALSE))
  expect_equal(zlwls(list(statistic = 0, df = 2))$p_value, 1)
})

test_that("zwlsr matches the hand computation on three studies", {
  z <- zwlsr(x1 = c(1, 2, 3), x2 = c(2, 2, 2), n1 = c(10, 10, 10), n2 = c(10, 10, 10))
  expect_equal(z$statistic, 0.9995673049526503, tolerance = 1e-12)
  expect_equal(z$df, 2)
  expect_equal(z$p_value, pf(z$statistic, 1, 2, lower.tail = FALSE))
})

test_that("zk matches the hand computation on three studies", {
  z <- zk(x1 = c(1, 2, 3), x2 = c(2, 2, 2), n1 = c(10, 10, 10), n2 = c(10, 10, 10))
  expect_equal(z$statistic, (19 / 9)^2 / (43 / 27), tolerance = 1e-12)
  expect_equal(z$df, 2)
  expect_equal(z$p_value, pf(z$statistic, 1, 2, lower.tail = FALSE))
})

test_that("zv follows its formula and floors a negative statistic", {
  x1 <- c(1, 2, 9); x2 <- c(2, 2, 2); n1 <- c(10, 12, 14); n2 <- c(11, 10, 15)
  p1 <- x1 / n1; p2 <- x2 / n2; t1 <- p1 * (1 - p1); t2 <- p2 * (1 - p2)
  w <- t1 / (n1 - 1) + t2 / (n2 - 1)
  a <- t1 * (1 + 3 * t1 * (n1 - 2)) / n1^3 + t2 * (1 + 3 * t2 * (n2 - 2)) / n2^3 +
    6 * t1 * t2 / (n1 * n2) - (t1 / n1 + t2 / n2)^2
  y <- p1 - p2
  tau <- sum(y / w) / sum(1 / w)
  z <- sum(((y - tau)^2 - w) / a) / sqrt(sum(((y - tau)^2 - w)^2 / a^2))
  expect_gt(z, 0)
  result <- zv(x1, x2, n1, n2)
  expect_equal(result$statistic, z^2, tolerance = 1e-12)
  expect_equal(result$p_value, pf(z^2, 1, 2, lower.tail = FALSE), tolerance = 1e-12)

  equal <- zv(c(10, 20, 30), c(5, 10, 15), c(100, 200, 300), c(100, 200, 300))
  expect_equal(equal$statistic, 10e-16)             # every squared deviation below its variance
  expect_equal(equal$p_value, 1, tolerance = 1e-6)
  none <- zv(c(0, 0), c(0, 0), c(10, 10), c(10, 10))
  expect_true(is.na(none$statistic) && is.na(none$p_value))
})

test_that("wilson_limits gives the Wilson score interval", {
  l <- wilson_limits(c(5, 0, 10), c(10, 10, 10))
  expect_equal(l$lower[1], 0.2366, tolerance = 1e-4)
  expect_equal(l$upper[1], 0.7634, tolerance = 1e-4)
  expect_equal(l$lower[2], 0)
  expect_equal(l$upper[2], qnorm(0.975)^2 / (10 + qnorm(0.975)^2))
  expect_equal(l$upper[3], 1)
})

test_that("qs follows its formula and is zero for equal differences", {
  x1 <- c(1, 2, 9); x2 <- c(2, 2, 2); n1 <- c(10, 12, 14); n2 <- c(11, 10, 15)
  l1 <- wilson_limits(x1, n1); l2 <- wilson_limits(x2, n2)
  a <- pmax(l1$lower * (1 - l1$lower) / n1 + l2$upper * (1 - l2$upper) / n2,
            l2$lower * (1 - l2$lower) / n2 + l1$upper * (1 - l1$upper) / n1)
  y <- x1 / n1 - x2 / n2
  q <- sum((y - sum(y / a) / sum(1 / a))^2 / a)
  result <- qs(x1, x2, n1, n2)
  expect_equal(result$statistic, q, tolerance = 1e-12)
  expect_equal(result$df, 2)
  expect_equal(result$p_value, exp(-q / 2), tolerance = 1e-12)
  expect_equal(qs(c(10, 20), c(5, 10), c(100, 200), c(100, 200))$statistic, 0)
})

test_that("tnew is T over the root of its estimated variance", {
  t <- random_table(1)
  parts <- var_d(t$x1, t$x2, t$n1, t$n2)
  result <- tnew(t$x1, t$x2, t$n1, t$n2)
  expect_equal(result$statistic, parts$t_xi / sqrt(sum(parts$d)), tolerance = 1e-12)
  expect_equal(result$p_value, pnorm(result$statistic, lower.tail = FALSE))
  swapped <- tnew(t$x2, t$x1, t$n2, t$n1)             # the arms can be exchanged
  expect_equal(swapped$statistic, result$statistic, tolerance = 1e-10)
})

test_that("test_results and all_tests list the eight tests in order", {
  results <- do.call(test_results, SMALL)
  expect_named(results, TEST_NAMES)
  table <- do.call(all_tests, SMALL)
  expect_equal(table$test, TEST_NAMES)
  expect_equal(table$statistic[1], 1710 / 2909, tolerance = 1e-13)
  expect_equal(table$p_value[6], results$ZK$p_value)
})

test_that("p_values rounds to four decimals and gives NA without a p-value", {
  p <- do.call(p_values, SMALL)
  expect_named(p, TEST_NAMES)
  expect_equal(unname(p), round(do.call(all_tests, SMALL)$p_value, 4))
  expect_equal(unname(p["QWLS"]), 0.7453)
  one <- p_values(c(1, 0, 0), c(2, 0, 0), c(10, 10, 10), c(10, 10, 10))  # one study with variance
  expect_true(all(is.na(one[c("QWLS", "ZWLS", "ZV", "ZWLSR")])))
  expect_false(anyNA(one[c("ZK", "Qs")]))
})

test_that("the tests equal the original functions on 1000 random tables", {
  different <- 0
  for (seed in 1:1000) {
    t <- random_table(seed)
    old <- legacy_p_values(t$x1, t$x2, t$n1, t$n2)
    new <- all_tests(t$x1, t$x2, t$n1, t$n2)
    same <- identical(unname(old[2, LEGACY_NAMES]), unname(p_values(t$x1, t$x2, t$n1, t$n2))) &&
      identical(unname(old[1, LEGACY_NAMES]), round(new$statistic, 4))
    different <- different + !same
  }
  expect_equal(different, 0)
})

test_that("the statistics equal the original functions bit for bit", {
  quiet <- function(expr) suppressWarnings(suppressMessages(expr))
  for (seed in 1:200) {
    t <- random_table(seed)
    q <- quiet(LEGACY$QWLS(t$x1, t$x2, t$n1, t$n2))
    new <- test_results(t$x1, t$x2, t$n1, t$n2)
    expect_identical(new$QWLS$statistic, q$Q)
    expect_identical(new$QWLS$p_value, q$pvalue)
    expect_identical(new$ZWLS$statistic, quiet(LEGACY$ZWLS(q))$ZWLS)
    expect_identical(new$ZLWLS$statistic, quiet(LEGACY$ZLWLS(q))$ZLWLS)
    expect_identical(new$ZWLSR$statistic, quiet(LEGACY$ZR(t$x1, t$x2, t$n1, t$n2))$ZWLSR)
    expect_identical(new$ZV$statistic, quiet(LEGACY$ZV(t$x1, t$x2, t$n1, t$n2))$Zsq)
    expect_identical(new$ZK$statistic, quiet(LEGACY$ZK(t$x1, t$x2, t$n1, t$n2))$ZK)
    expect_identical(new$Qs$statistic, quiet(LEGACY$Zhang(t$x1, t$x2, t$n1, t$n2))$Qs)
    expect_identical(new$Tnew$statistic, quiet(LEGACY$Tnew(t$x1, t$x2, t$n1, t$n2))$teststat)
  }
})

test_that("tables with studies without events equal the original functions", {
  for (seed in 1:200) {
    set.seed(seed)
    k <- 6
    n1 <- sample(5:60, k, replace = TRUE)
    n2 <- sample(5:60, k, replace = TRUE)
    x1 <- rbinom(k, n1, 0.02)
    x2 <- rbinom(k, n2, 0.02)
    old <- tryCatch(legacy_p_values(x1, x2, n1, n2), error = function(e) NULL)
    new <- p_values(x1, x2, n1, n2)
    if (is.null(old)) {
      expect_true(anyNA(new))  # the original stops; here the table has no p-value
    } else {
      expect_identical(unname(old[2, LEGACY_NAMES]), unname(new))
    }
  }
})
