# -----------------------------------------------------------------------------
# File:    R/designs.R
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328.
#          Table 1, Figures 1 to 3, Tables 7 to 15.
# Purpose: The settings of the simulations: the three designs of the sample
#          sizes n1, the three settings of the probabilities pi1 for the size
#          and for the power runs, the grids of C (n2 = C n1) and of u (upper
#          end of the risk differences), and the list of simulation blocks
#          (one block = one design, one pi setting, one k).
# Inputs:  None.
# Outputs: None.
# Usage:   source("R/setup.R"); n1_design("exponential", 10); blocks("size")
# Source:  size_fcns.R, size_scenarios.R, power_fcns.R, power_scenarios.R
#          (2018-05-15): generate.n, Main.simulations, size_cases, power_cases.
# -----------------------------------------------------------------------------

# The designs of n1, in the order of Figures 1, 2, 3.
N1_DESIGNS <- list(
  exponential = list(figure = 1, file = "n1-exponential",
                     formula = "n1i = 20 x 2^((i - 1) mod 7), 1 <= i <= k"),
  step25 = list(figure = 2, file = "n1-step25", first = 50, step = 25,
                formula = "n11 = 50, n1i = n1,i-1 + 25 i, 2 <= i <= k"),
  step5 = list(figure = 3, file = "n1-step5", first = 15, step = 5,
               formula = "n11 = 15, n1i = n1,i-1 + 5 i, 2 <= i <= k"))

# The settings of pi1: constant, or drawn from a uniform distribution.
PI_SETTINGS <- list(
  size = list(
    constant = list(file = "pi-constant", value = 0.01, label = "0.01 x 1K"),
    uniform_narrow = list(file = "pi-uniform-0.001-0.05", lower = 0.001, upper = 0.05,
                          label = "U(0.001, 0.05)"),
    uniform_wide = list(file = "pi-uniform-0.001-0.20", lower = 0.001, upper = 0.20,
                        label = "U(0.001, 0.20)")),
  power = list(
    constant = list(file = "pi-constant", value = 0.01, label = "0.01 x 1K"),
    uniform_narrow = list(file = "pi-uniform-0.005-0.01", lower = 0.005, upper = 0.01,
                          label = "U(0.005, 0.01)"),
    uniform_wide = list(file = "pi-uniform-0.005-0.20", lower = 0.005, upper = 0.20,
                        label = "U(0.005, 0.20)")))

K_VALUES <- c(10, 15, 20)  # numbers of studies
XI_LOWER <- -0.005         # smallest risk difference of the power runs
FIRST_POWER_TABLE <- 7     # Tables 7 to 15: design by pi setting

#' Sample sizes that start at `first` and grow by `step` times the index.
#'
#' @param k Number of studies.
#' @param first Sample size of study 1.
#' @param step n_(i+1) = n_i + step * i.
#' @return Numeric vector of length `k`.
generate_n <- function(k, first, step) {
  output <- numeric(k)
  output[1] <- first
  for (i in 1:(k - 1)) output[i + 1] <- output[i] + step * i
  output
}

#' Sample sizes n1 of a design.
#'
#' @param design "exponential", "step25" or "step5".
#' @param k Number of studies.
#' @return Numeric vector of length `k`.
n1_design <- function(design, k) {
  if (design == "exponential") return(20 * 2^((seq(1, k, 1) - 1) %% 7))
  d <- N1_DESIGNS[[design]]
  if (is.null(d)) stop("unknown design: ", design)
  generate_n(k, d$first, d$step)
}

#' Probabilities pi1 of a setting.
#'
#' A uniform setting draws `k` new random numbers.
#'
#' @param setting One element of `PI_SETTINGS$size` or `PI_SETTINGS$power`.
#' @param k Number of studies.
#' @return Numeric vector of length `k`.
draw_pi <- function(setting, k) {
  # Draws from the stream of the block, started by set.seed(8791) in simulate_block(); the
  # order of the draws is what reproduces the 2018 runs.
  if (!is.null(setting$value)) rep(setting$value, k) else runif(k, setting$lower, setting$upper)
}

#' Grid of the simulations.
#'
#' @param kind "size": C = 1, ..., 10 with n2 = C n1; "power": ten values of
#'   u from 0.05 to 0.10.
#' @return Numeric vector of length 10.
grid_values <- function(kind) {
  if (kind == "size") seq(1, 10, 1) else seq(0.05, 0.10, length = 10)
}

#' Risk differences of the power runs.
#'
#' @param u Largest risk difference.
#' @param k Number of studies.
#' @return `k` equally spaced values from -0.005 to `u`.
xi_grid <- function(u, k) seq(XI_LOWER, u, length = k)

#' Name of the grid column in the stored runs.
#'
#' @param kind "size" or "power".
#' @return "C" or "u".
grid_name <- function(kind) if (kind == "size") "C" else "u"

#' The simulation blocks of a kind of run.
#'
#' @param kind "size" or "power".
#' @param designs Designs to list (all three by default).
#' @return Data frame with one row per block, ordered by design, pi setting
#'   and k: `design`, `pi`, `k`, `table` (number of the power table, NA for
#'   size), `file` (name of the stored run).
blocks <- function(kind, designs = names(N1_DESIGNS)) {
  rows <- list()
  for (design in designs) {
    for (pi in names(PI_SETTINGS[[kind]])) {
      for (k in K_VALUES) {
        table <- if (kind == "power") {
          FIRST_POWER_TABLE + 3 * (N1_DESIGNS[[design]]$figure - 1) +
            match(pi, names(PI_SETTINGS$power)) - 1
        } else {
          NA
        }
        rows[[length(rows) + 1]] <- data.frame(
          design = design, pi = pi, k = k, table = table,
          file = sprintf("%s_%s_k%d.csv", N1_DESIGNS[[design]]$file,
                         PI_SETTINGS[[kind]][[pi]]$file, k))
      }
    }
  }
  do.call(rbind, rows)
}

#' The settings of the size comparison (Table 1 of the paper).
#'
#' @return Data frame with one row per design and pi setting: `figure`,
#'   `design`, `n1`, `pi1`, `k`, `C`.
settings_table <- function() {
  rows <- list()
  for (design in names(N1_DESIGNS)) {
    for (pi in PI_SETTINGS$size) {
      rows[[length(rows) + 1]] <- data.frame(
        figure = N1_DESIGNS[[design]]$figure, design = design,
        n1 = N1_DESIGNS[[design]]$formula, pi1 = pi$label,
        k = paste(K_VALUES, collapse = " "),
        C = paste(grid_values("size"), collapse = " "))
    }
  }
  do.call(rbind, rows)
}
