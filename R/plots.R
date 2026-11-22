# -----------------------------------------------------------------------------
# File:    R/plots.R
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328.
#          Figures 1 to 3.
# Purpose: The size figures: empirical size of the eight tests against C
#          (n2 = C n1), one panel per pi setting (columns) and k (rows).
# Inputs:  None.
# Outputs: None.
# Usage:   source("R/setup.R"); size_figure(size_plot_data(rates), "figure.pdf")
# Source:  Size figures of 2018-01-23 (R 3.4.3, ggplot2).
# -----------------------------------------------------------------------------

library(ggplot2)

# The tests in the order of the legend, with colour, line type and symbol.
TEST_STYLES <- data.frame(
  test = c("Tnew", "Qs", "QWLS", "ZK", "ZLWLS", "ZV", "ZWLS", "ZWLSR"),
  colour = c("#1B9E77", "#D95F02", "#7570B3", "#E7298A", "#66A61E", "#E6AB02",
             "#A6761D", "#666666"),
  linetype = c("dashed", "solid", "solid", "dashed", "solid", "dotted", "solid", "dotted"),
  shape = c(9, 16, 12, 2, 3, 4, 0, 15),
  stringsAsFactors = FALSE)

#' The values a size figure plots.
#'
#' @param rates Rejection rates of the size runs of one design
#'   (`read_blocks()`).
#' @return Data frame ordered by pi setting, k, C and test: `pi` (label of
#'   the pi setting), `k`, `C`, `test`, `size` (four decimals, text).
size_plot_data <- function(rates) {
  labels <- vapply(PI_SETTINGS$size, function(s) s$label, "")
  data.frame(pi = unname(labels[rates$pi]), k = rates$k, C = rates$C,
             test = rates$test, size = sprintf("%.4f", rates$rate))
}

#' Draw a size figure.
#'
#' @param plot_data Data frame of `size_plot_data()`.
#' @param file Path of the pdf file.
#' @param settings Settings of the paper (`alpha`, `figure_size`).
#' @return The plot, invisibly.
size_figure <- function(plot_data, file, settings = PAPER) {
  d <- plot_data
  d$size <- as.numeric(d$size)
  d$pi <- factor(d$pi, levels = unique(d$pi))
  d$k <- factor(paste("K =", d$k), levels = paste("K =", sort(unique(d$k))))
  d$test <- factor(d$test, levels = TEST_STYLES$test)
  plot <- ggplot(d, aes(x = C, y = size, colour = test, linetype = test, shape = test)) +
    geom_hline(yintercept = settings$alpha, linetype = "dashed") +
    geom_line() +
    geom_point(size = 1.2) +
    facet_grid(k ~ pi) +
    scale_colour_manual(name = "Test", values = setNames(TEST_STYLES$colour, TEST_STYLES$test)) +
    scale_linetype_manual(name = "Test",
                          values = setNames(TEST_STYLES$linetype, TEST_STYLES$test)) +
    scale_shape_manual(name = "Test", values = setNames(TEST_STYLES$shape, TEST_STYLES$test)) +
    labs(x = "C", y = "Size") +
    theme_bw(base_size = 8)
  ggsave(file, plot, width = settings$figure_size, height = settings$figure_size)
  invisible(plot)
}
