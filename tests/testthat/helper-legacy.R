# -----------------------------------------------------------------------------
# File:    tests/testthat/helper-legacy.R
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328.
# Purpose: Loaded before the tests: the functions of R/, the functions of
#          the original runs in their own environment (LEGACY), the data
#          vectors of the original real-data script, and random tables.
# Inputs:  R/, checks/legacy/.
# Usage:   Rscript tests/testthat.R
# -----------------------------------------------------------------------------

ROOT <- normalizePath(file.path(testthat::test_path(), "..", ".."))
source(file.path(ROOT, "R", "setup.R"))

LEGACY <- new.env()
sys.source(file.path(ROOT, "checks", "legacy", "size_fcns.R"), LEGACY)
LEGACY$n <- 7  # the period of the first design of n1 is a global of the original runs
LEGACY_POWER <- new.env()
sys.source(file.path(ROOT, "checks", "legacy", "power_fcns.R"), LEGACY_POWER)
LEGACY_POWER$n <- 7
source(file.path(ROOT, "checks", "legacy", "real_data_vectors.R"))

# Name of each test in the columns of the original p.values().
LEGACY_NAMES <- c(QWLS = "QWLS", ZWLS = "ZWLS", ZLWLS = "ZLWLS", ZWLSR = "ZWLSR", ZV = "ZV",
                  ZK = "ZK", Qs = "Qs", Tnew = "T1")

#' The original p.values() without its messages.
legacy_p_values <- function(x1, x2, n1, n2) {
  suppressWarnings(suppressMessages(LEGACY$p.values(x1, x2, n1, n2)))
}

#' A random table of k studies: sparse counts, unequal sample sizes.
#'
#' @param seed Seed of the table.
#' @return List: `x1`, `x2`, `n1`, `n2`.
random_table <- function(seed) {
  set.seed(seed)
  k <- sample(3:25, 1)
  n1 <- sample(5:3000, k, replace = TRUE)
  n2 <- sample(5:3000, k, replace = TRUE)
  p <- if (seed %% 3 == 0) rep(0.004, k) else runif(k, 0.001, 0.3)
  list(x1 = rbinom(k, n1, p), x2 = rbinom(k, n2, p), n1 = n1, n2 = n2)
}

# A table of three studies of ten per arm: risk differences -0.1, 0, 0.1.
SMALL <- list(x1 = c(1, 2, 3), x2 = c(2, 2, 2), n1 = c(10, 10, 10), n2 = c(10, 10, 10))
