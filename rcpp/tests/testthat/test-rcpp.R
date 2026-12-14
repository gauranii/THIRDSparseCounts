# -----------------------------------------------------------------------------
# File:    rcpp/tests/testthat/test-rcpp.R
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328.
# Purpose: Unit tests of the Rcpp version: every C++ function of rcpp/src/
#          against the R function of the same name, under fixed seeds. The
#          two must give identical() values and leave the random number
#          generator in the same state: p_values() on tables worked out by
#          hand, on edge cases, on the three data sets of the paper and on
#          5000 random tables; simulate_block() on every block of the size
#          and the power runs.
# Inputs:  R/*.R, rcpp/src/, data/*.csv.
# Outputs: None.
# Usage:   Rscript rcpp/tests/testthat.R
# -----------------------------------------------------------------------------

source("../../../R/setup.R")

# The R functions, kept apart: they call each other, never the C++ functions.
R_VERSION <- new.env(parent = globalenv())
for (file in c("moments.R", "tests.R", "designs.R", "simulation.R")) {
  sys.source(file.path(REPO_ROOT, "R", file), envir = R_VERSION)
}

# From here on the functions of the same names are the C++ functions.
source(file.path(REPO_ROOT, "rcpp", "R", "load.R"))

#' Call the R and the C++ function of a name with the same arguments under
#' the same seed, and expect the same value (or an error from both) and the
#' same state of the random number generator afterwards.
#'
#' @param name Name of the function.
#' @param ... Its arguments.
#' @param seed Seed set before each call.
#' @return The value of the R function, invisibly.
expect_same <- function(name, ..., seed = 1) {
  run <- function(f) {
    set.seed(seed)
    value <- tryCatch(suppressWarnings(f(...)), error = function(e) "an error")
    list(value = value, state = .Random.seed)
  }
  r <- run(get(name, envir = R_VERSION))
  cpp <- run(get(name, envir = globalenv()))
  expect_identical(cpp$value, r$value, label = paste(name, "in C++"))
  expect_identical(cpp$state, r$state, label = paste("random number state after", name))
  invisible(r$value)
}

test_that("the loader replaces p_values and simulate_block, with the R arguments", {
  expect_setequal(RCPP_FUNCTIONS, c("p_values", "simulate_block"))
  for (name in RCPP_FUNCTIONS) {
    expect_identical(formals(get(name)), formals(get(name, envir = R_VERSION)))
  }
})

test_that("p_values in C++ equals R on small tables", {
  expect_same("p_values", c(1, 2, 3), c(2, 2, 2), c(10, 10, 10), c(10, 10, 10))
  expect_same("p_values", c(1, 0, 2, 0), c(0, 1, 1, 3), c(20, 40, 80, 15), c(20, 40, 80, 30))
  # Integer counts, as rbinom() returns them.
  expect_same("p_values", c(1L, 0L, 2L), c(0L, 1L, 1L), c(20, 40, 80), c(60, 120, 240))
})

test_that("p_values in C++ equals R on the edge cases (missing p-values)", {
  # No events at all: every variance is zero.
  p <- expect_same("p_values", c(0, 0, 0), c(0, 0, 0), c(20, 30, 40), c(20, 30, 40))
  expect_true(anyNA(p))
  # One study left with a variance: no degrees of freedom.
  expect_same("p_values", c(1, 0, 0), c(0, 0, 0), c(20, 30, 40), c(20, 30, 40))
  # Two studies, all events, small and large samples.
  expect_same("p_values", c(2, 0), c(0, 3), c(2, 3), c(2, 3))
  expect_same("p_values", c(20, 30), c(20, 30), c(20, 30), c(20, 30))
  expect_same("p_values", c(1, 2, 5), c(30, 40, 90), c(12800, 2560, 640), c(128000, 25600, 6400))
  # A sample size below the power of pi_mom (the plain power is used).
  expect_same("p_values", c(1, 1, 0), c(0, 1, 1), c(2, 3, 4), c(3, 2, 4))
})

test_that("p_values in C++ equals R on the three data sets of the paper", {
  for (name in names(STUDY_DATA)) {
    data <- read_study_data(name, PATHS)
    expect_same("p_values", data$events_treatment, data$events_control,
                data$n_treatment, data$n_control)
  }
})

test_that("p_values in C++ equals R on 5000 random tables", {
  set.seed(2019)
  tables <- lapply(1:5000, function(i) {
    k <- sample(2:20, 1)
    n1 <- sample(c(2:30, 50, 100, 1000, 12800), k, replace = TRUE)
    n2 <- sample(c(2:30, 50, 200, 2560, 128000), k, replace = TRUE)
    p <- runif(1, 0, 0.3)
    x1 <- rbinom(k, n1, p)
    if (i %% 10 == 0) x1[] <- 0L
    list(x1 = x1, x2 = rbinom(k, n2, min(1, p * runif(1, 0, 2))), n1 = n1, n2 = n2)
  })
  r <- lapply(tables, function(t) R_VERSION$p_values(t$x1, t$x2, t$n1, t$n2))
  cpp <- lapply(tables, function(t) p_values(t$x1, t$x2, t$n1, t$n2))
  expect_identical(cpp, r)
  expect_true(any(vapply(r, anyNA, TRUE)))
})

test_that("simulate_block in C++ equals R on every block of the size and the power runs", {
  for (kind in c("size", "power")) {
    block_table <- blocks(kind)
    for (row in seq_len(nrow(block_table))) {
      b <- block_table[row, ]
      expect_same("simulate_block", kind, b$design, b$pi, b$k, 20)
    }
  }
})

test_that("simulate_block in C++ equals R with another seed, B and level", {
  expect_same("simulate_block", "size", "exponential", "uniform_wide", 15, 50, seed = 1)
  expect_same("simulate_block", "power", "step5", "uniform_narrow", 20, 37, seed = 20190, alpha = 0.1)
  expect_same("simulate_block", "size", "step25", "constant", 10, 0)
  # Errors after the seed is set, as in R.
  expect_same("simulate_block", "size", "no-such-design", "constant", 10, 5)
  expect_same("simulate_block", "size", "step5", "no-such-setting", 10, 5)
})
