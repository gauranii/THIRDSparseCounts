# -----------------------------------------------------------------------------
# File:    tests/testthat/test-designs.R
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328.
# Purpose: Unit tests of R/designs.R: the designs of n1, the pi settings, the
#          grids and the list of simulation blocks.
# Usage:   Rscript tests/testthat.R
# -----------------------------------------------------------------------------

test_that("generate_n adds the step times the index", {
  expect_equal(generate_n(5, 50, 25), c(50, 75, 125, 200, 300))
  expect_equal(generate_n(4, 15, 5), c(15, 20, 30, 45))
  expect_equal(generate_n(6, 15, 5), LEGACY$generate.n(6, 15, 5))
})

test_that("n1_design gives the three designs", {
  expect_equal(n1_design("exponential", 10), c(20, 40, 80, 160, 320, 640, 1280, 20, 40, 80))
  expect_equal(n1_design("step25", 3), c(50, 75, 125))
  expect_equal(n1_design("step5", 3), c(15, 20, 30))
  expect_length(n1_design("step5", 20), 20)
  expect_error(n1_design("other", 3), "unknown design")
})

test_that("draw_pi repeats a constant and draws a uniform setting from the stream", {
  expect_equal(draw_pi(PI_SETTINGS$size$constant, 4), rep(0.01, 4))
  set.seed(5)
  drawn <- draw_pi(PI_SETTINGS$size$uniform_wide, 6)
  set.seed(5)
  expect_identical(drawn, runif(6, 0.001, 0.20))
  expect_true(all(drawn > 0.001 & drawn < 0.20))
  set.seed(5)
  expect_true(all(draw_pi(PI_SETTINGS$power$uniform_narrow, 50) < 0.01))
})

test_that("grid_values, grid_name and xi_grid give the grids of the runs", {
  expect_equal(grid_values("size"), 1:10)
  expect_equal(round(grid_values("power"), 4),
               c(0.05, 0.0556, 0.0611, 0.0667, 0.0722, 0.0778, 0.0833, 0.0889, 0.0944, 0.1))
  expect_equal(grid_name("size"), "C")
  expect_equal(grid_name("power"), "u")
  xi <- xi_grid(0.05, 12)
  expect_equal(range(xi), c(-0.005, 0.05))
  expect_equal(diff(xi), rep(0.055 / 11, 11))
})

test_that("blocks lists 27 blocks per kind with table numbers and file names", {
  size <- blocks("size")
  expect_equal(nrow(size), 27)
  expect_true(all(is.na(size$table)))
  expect_equal(size$file[1], "n1-exponential_pi-constant_k10.csv")
  expect_equal(size$file[27], "n1-step5_pi-uniform-0.001-0.20_k20.csv")
  expect_equal(anyDuplicated(size$file), 0)
  power <- blocks("power")
  expect_equal(as.vector(table(power$table)), rep(3, 9))
  expect_equal(unique(power$table), 7:15)
  expect_equal(power$table[power$design == "step25" & power$pi == "uniform_wide"], rep(12, 3))
  expect_equal(nrow(blocks("size", "step5")), 9)
  expect_equal(unique(blocks("power", "step5")$table), 13:15)
})

test_that("settings_table has one row per design and pi setting", {
  table <- settings_table()
  expect_equal(nrow(table), 9)
  expect_equal(table$figure, rep(1:3, each = 3))
  expect_equal(table$pi1[1:3], c("0.01 x 1K", "U(0.001, 0.05)", "U(0.001, 0.20)"))
  expect_equal(unique(table$k), "10 15 20")
  expect_equal(unique(table$C), "1 2 3 4 5 6 7 8 9 10")
})
