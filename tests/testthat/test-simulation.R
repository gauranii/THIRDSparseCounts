# -----------------------------------------------------------------------------
# File:    tests/testthat/test-simulation.R
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328.
# Purpose: Unit tests of R/simulation.R: one block against the original
#          simulation function under the same seed, the stored runs and the
#          tables made from them.
# Usage:   Rscript tests/testthat.R
# -----------------------------------------------------------------------------

#' Rejection rates of the original Main.simulations() for a size block.
legacy_size <- function(design, pi, k, B) {
  n1 <- if (design == "exponential") list(n = 7, indicator = 2) else
    list(a = N1_DESIGNS[[design]]$first, b = N1_DESIGNS[[design]]$step, indicator = 4)
  s <- PI_SETTINGS$size[[pi]]
  setting <- if (is.null(s$value)) list(a = s$lower, b = s$upper, indicator = 2) else
    list(p = s$value, indicator = 1)
  capture.output(rates <- suppressMessages(suppressWarnings(LEGACY$Main.simulations(
    B = B, K = k, C = seq(1, 10, 1), Pi = setting, N1 = n1, D = list(d = 0, indicator = 1)))))
  rates
}

test_that("simulate_block returns counts per grid value", {
  run <- simulate_block("size", "step5", "constant", 10, 20)
  expect_named(run, c("C", TEST_NAMES, "B", "discarded"))
  expect_equal(run$C, 1:10)
  expect_true(all(run[TEST_NAMES] >= 0 & run[TEST_NAMES] <= 20))
  expect_equal(run$B, rep(20, 10))
  expect_identical(run, simulate_block("size", "step5", "constant", 10, 20))
  expect_false(identical(run, simulate_block("size", "step5", "constant", 10, 20, seed = 1)))
})

test_that("simulate_block equals the original size simulation under the same seed", {
  for (case in list(c("exponential", "constant"), c("step25", "uniform_wide"),
                    c("step5", "uniform_narrow"))) {
    run <- simulate_block("size", case[1], case[2], 10, 40)
    old <- legacy_size(case[1], case[2], 10, 40)
    expect_equal(unname(as.matrix(run[TEST_NAMES])) / 40, unname(old), tolerance = 1e-12)
  }
})

test_that("simulate_block equals the original power simulation under the same seed", {
  run <- simulate_block("power", "exponential", "uniform_wide", 15, 40)
  capture.output(old <- suppressMessages(suppressWarnings(LEGACY_POWER$Main.simulations(
    B = 40, K = 15, Pi = list(a = 0.005, b = 0.20, indicator = 2),
    N1 = list(n = 7, indicator = 2), U = seq(0.05, 0.10, length = 10)))))
  expect_equal(unname(as.matrix(run[TEST_NAMES])) / 40, unname(old), tolerance = 1e-12)
  expect_equal(run$u, as.numeric(rownames(old)))
})

test_that("simulate_block discards and redraws tables without a p-value", {
  run <- simulate_block("size", "step5", "constant", 3, 5)
  expect_gt(sum(run$discarded), 0)  # three small studies, pi = 0.01: many draws lack events
  expect_equal(run$B, rep(5, 10))
  expect_true(all(run[TEST_NAMES] <= 5))
})

test_that("runs_folder chooses the archive, a rerun archive or a results folder", {
  paths <- list(archive = "/repo/archive", output = "/out", results = "/out/results")
  expect_equal(runs_folder("size", list(rerun = FALSE, B = 200), paths), "/repo/archive/size")
  expect_equal(runs_folder("power", list(rerun = TRUE, B = 10000), paths), "/out/archive/power")
  expect_equal(runs_folder("size", list(rerun = TRUE, B = 200), paths),
               "/out/results/runs/B200/size")
})

test_that("run_blocks stores blocks and read_blocks reads their rates", {
  folder <- file.path(tempfile(), "size")
  block_table <- blocks("size", "step5")[1:2, ]
  capture.output(files <- run_blocks("size", block_table, folder, B = 10))
  expect_equal(basename(files), block_table$file)
  expect_equal(readLines(files[1])[1], "C,QWLS,ZWLS,ZLWLS,ZWLSR,ZV,ZK,Qs,Tnew,B,discarded")
  rates <- read_blocks("size", block_table, folder)
  expect_equal(nrow(rates), 2 * 10 * 8)
  expect_named(rates, c("design", "pi", "k", "table", "C", "test", "count", "B", "rate"))
  expect_equal(rates$rate, rates$count / 10)
  expect_equal(rates$test[1:8], TEST_NAMES)
  first <- simulate_block("size", "step5", "constant", 10, 10)
  expect_equal(rates$count[1:8], as.numeric(first[1, TEST_NAMES]))
  expect_error(read_blocks("size", blocks("size", "step5")[1:3, ], folder), "1 stored runs not found")
})

test_that("run_blocks gives the same files with two processes", {
  one <- file.path(tempfile(), "size")
  two <- file.path(tempfile(), "size")
  block_table <- blocks("size", "exponential")[1:2, ]
  capture.output(a <- run_blocks("size", block_table, one, B = 5, cores = 1))
  capture.output(b <- run_blocks("size", block_table, two, B = 5, cores = 2))
  expect_identical(lapply(a, readLines), lapply(b, readLines))
})

test_that("simulated_rates reruns into the output folder and power_table lays out a table", {
  output <- tempfile()
  paths <- project_paths(REPO_ROOT, output)
  opts <- list(rerun = TRUE, B = 4, cores = 1)
  capture.output(rates <- simulated_rates("power", "step5", opts, paths))
  expect_true(file.exists(file.path(output, "results", "runs", "B4", "power",
                                    "n1-step5_pi-constant_k10.csv")))
  expect_equal(sort(unique(rates$table)), 13:15)
  table <- power_table(rates, 14)
  expect_named(table, c("k", "u", TEST_NAMES))
  expect_equal(table$k, rep(c(10, 15, 20), each = 10))
  expect_equal(table$u[1:3], c(0.05, 0.0556, 0.0611))
  expect_match(table$Tnew, "^[01]\\.[0-9]{4}$")
  part <- rates[rates$table == 14 & rates$test == "QWLS", ]
  expect_equal(as.numeric(table$QWLS), part$rate)
  expect_error(simulated_rates("power", "step5", list(rerun = FALSE, B = 4, cores = 1),
                               project_paths(tempfile(), output)), "stored runs not found")
})
