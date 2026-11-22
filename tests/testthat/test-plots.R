# -----------------------------------------------------------------------------
# File:    tests/testthat/test-plots.R
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328.
# Purpose: Unit tests of R/plots.R: the values a size figure plots and the
#          figure file.
# Usage:   Rscript tests/testthat.R
# -----------------------------------------------------------------------------

example_rates <- function() {
  block_table <- blocks("size", "step5")
  rows <- list()
  for (b in seq_len(nrow(block_table))) {
    for (C in 1:10) {
      rows[[length(rows) + 1]] <- data.frame(
        design = "step5", pi = block_table$pi[b], k = block_table$k[b], table = NA, C = C,
        test = TEST_NAMES, count = seq(0, 70, 10) + C, B = 1000)
    }
  }
  rates <- do.call(rbind, rows)
  rates$rate <- rates$count / rates$B
  rates
}

test_that("TEST_STYLES has a style for every test", {
  expect_setequal(TEST_STYLES$test, TEST_NAMES)
  expect_equal(anyDuplicated(TEST_STYLES$colour), 0)
})

test_that("size_plot_data labels the pi settings and formats the sizes", {
  d <- size_plot_data(example_rates())
  expect_named(d, c("pi", "k", "C", "test", "size"))
  expect_equal(nrow(d), 9 * 10 * 8)
  expect_equal(unique(d$pi), c("0.01 x 1K", "U(0.001, 0.05)", "U(0.001, 0.20)"))
  expect_equal(d$size[1:2], c("0.0010", "0.0110"))
})

test_that("size_figure writes a pdf with nine panels", {
  file <- tempfile(fileext = ".pdf")
  plot <- size_figure(size_plot_data(example_rates()), file)
  expect_gt(file.size(file), 5000)
  layout <- ggplot_build(plot)$layout$layout
  expect_equal(nrow(layout), 9)
  expect_equal(levels(layout$k), c("K = 10", "K = 15", "K = 20"))
})
