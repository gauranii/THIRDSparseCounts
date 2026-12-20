# -----------------------------------------------------------------------------
# File:    R/simulation.R
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328.
#          Figures 1 to 3, Tables 7 to 15.
# Purpose: The Monte Carlo runs: rejection counts of the eight tests at level
#          0.05 for one block (one design of n1, one pi setting, one k) over
#          the ten grid values, the stored runs (one csv file per block), and
#          the rejection rates read from them.
# Inputs:  archive/size/*.csv, archive/power/*.csv (stored runs).
# Outputs: with rerun, the stored runs of the blocks computed.
# Usage:   source("R/setup.R"); simulate_block("size", "exponential", "constant", 10, 200)
# Source:  size_fcns.R, power_fcns.R (2018-05-15): Main.simulations.
# -----------------------------------------------------------------------------

#' Rejection counts of one block.
#'
#' The random numbers follow one stream from the seed: for every grid value,
#' the probabilities of a uniform pi setting are drawn first, then pairs of
#' binomial vectors until `B` of them give a p-value for every test. A pair
#' for which some test has no p-value is discarded and drawn again.
#'
#' @param kind "size" (equal risk differences, n2 = C n1) or "power" (risk
#'   differences from -0.005 to u, n2 = n1).
#' @param design Design of n1: "exponential", "step25" or "step5".
#' @param pi Name of the pi setting in `PI_SETTINGS[[kind]]`.
#' @param k Number of studies.
#' @param B Number of replications per grid value.
#' @param seed Seed, set once at the start of the block.
#' @param alpha Level of the tests.
#' @return Data frame with one row per grid value: `C` or `u` (rounded to
#'   four decimals), the rejection counts of the eight tests, `B`,
#'   `discarded` (number of discarded draws).
simulate_block <- function(kind, design, pi, k, B, seed = PAPER$seed, alpha = PAPER$alpha) {
  setting <- PI_SETTINGS[[kind]][[pi]]
  grid <- grid_values(kind)
  counts <- matrix(0, nrow = length(grid), ncol = length(TEST_NAMES),
                   dimnames = list(NULL, TEST_NAMES))
  discarded <- numeric(length(grid))

  set.seed(seed)
  for (i in seq_along(grid)) {
    prob1 <- draw_pi(setting, k)
    n1 <- n1_design(design, k)
    if (kind == "size") {
      prob2 <- prob1 + rep(0, k)
      n2 <- grid[i] * n1
    } else {
      prob2 <- prob1 + xi_grid(grid[i], k)
      n2 <- n1
    }

    b <- 0
    while (b < B) {
      x1 <- rbinom(n = k, size = n1, prob = prob1)
      x2 <- rbinom(n = k, size = n2, prob = prob2)
      p <- p_values(x1, x2, n1, n2)
      if (anyNA(p)) {
        discarded[i] <- discarded[i] + 1
      } else {
        counts[i, ] <- counts[i, ] + (p <= alpha)
        b <- b + 1
      }
    }
  }

  out <- data.frame(grid = round(grid, 4), counts, B = B, discarded = discarded)
  names(out)[1] <- grid_name(kind)
  out
}

#' Folder of the stored runs.
#'
#' The runs of the paper (B = 10000) are in archive/. A rerun with that B
#' writes to archive/ of the output folder, a rerun with another B to
#' results/runs/B<B>/.
#'
#' @param kind "size" or "power".
#' @param opts Options with `rerun` and `B`.
#' @param paths Project paths.
#' @param settings Settings of the paper (`B`).
#' @return Path of the folder.
runs_folder <- function(kind, opts, paths, settings = PAPER) {
  if (!opts$rerun) return(file.path(paths$archive, kind))
  if (opts$B == settings$B) return(file.path(paths$output, "archive", kind))
  file.path(paths$results, "runs", sprintf("B%d", opts$B), kind)
}

#' Compute blocks and store each as a csv file.
#'
#' The blocks run in parallel processes; each sets its own seed, so the
#' result does not depend on the number of processes.
#'
#' @param kind "size" or "power".
#' @param block_table Rows of `blocks(kind)` to compute.
#' @param folder Folder the files are written to.
#' @param B Number of replications per grid value.
#' @param cores Number of parallel processes.
#' @param settings Settings of the paper (`seed`, `alpha`).
#' @return The paths of the files written, invisibly.
run_blocks <- function(kind, block_table, folder, B, cores = 1, settings = PAPER) {
  dir.create(folder, showWarnings = FALSE, recursive = TRUE)
  one <- function(row) {
    block <- block_table[row, ]
    result <- simulate_block(kind, block$design, block$pi, block$k, B,
                             seed = settings$seed, alpha = settings$alpha)
    file <- file.path(folder, block$file)
    write_csv(result, file)
    file
  }
  files <- parallel::mclapply(seq_len(nrow(block_table)), one, mc.cores = cores,
                              mc.preschedule = FALSE)
  failed <- vapply(files, function(f) inherits(f, "try-error") || is.null(f), TRUE)
  if (any(failed)) stop("blocks failed: ", paste(block_table$file[failed], collapse = ", "))
  # Printed here, in block order, and not by the parallel processes: lines
  # printed at the same time by two processes can mix, and the printed
  # output must not depend on which block ends first.
  for (file in unlist(files)) log_message("wrote %s", file)
  invisible(unlist(files))
}

#' Rejection rates of stored runs.
#'
#' @param kind "size" or "power".
#' @param block_table Rows of `blocks(kind)` to read.
#' @param folder Folder of the stored runs.
#' @return Data frame in long form, ordered as `block_table`, grid value and
#'   test: `design`, `pi`, `k`, `table`, `C` or `u`, `test`, `count`, `B`,
#'   `rate` (count / B).
read_blocks <- function(kind, block_table, folder) {
  files <- file.path(folder, block_table$file)
  missing <- files[!file.exists(files)]
  if (length(missing) > 0) {
    stop(sprintf("%d stored runs not found, the first is %s; compute them with --rerun",
                 length(missing), missing[1]), call. = FALSE)
  }
  rows <- list()
  for (b in seq_len(nrow(block_table))) {
    run <- read.csv(files[b])
    for (g in seq_len(nrow(run))) {
      rows[[length(rows) + 1]] <- data.frame(
        design = block_table$design[b], pi = block_table$pi[b], k = block_table$k[b],
        table = block_table$table[b], grid = run[g, 1], test = TEST_NAMES,
        count = as.numeric(run[g, TEST_NAMES]), B = run$B[g])
    }
  }
  out <- do.call(rbind, rows)
  out$rate <- out$count / out$B
  names(out)[names(out) == "grid"] <- grid_name(kind)
  out
}

#' Rejection rates of the designs of a script.
#'
#' @param kind "size" or "power".
#' @param designs Designs of n1.
#' @param opts Options with `rerun`, `B`, `cores`.
#' @param paths Project paths.
#' @param settings Settings of the paper.
#' @return The data frame of `read_blocks()`.
simulated_rates <- function(kind, designs, opts, paths, settings = PAPER) {
  block_table <- blocks(kind, designs)
  folder <- runs_folder(kind, opts, paths, settings)
  if (opts$rerun) run_blocks(kind, block_table, folder, opts$B, opts$cores, settings)
  read_blocks(kind, block_table, folder)
}

#' One power table of the paper.
#'
#' @param rates Rejection rates of the power runs (`read_blocks()`).
#' @param number Number of the table (7 to 15).
#' @return Data frame with one row per k and u: `k`, `u`, and the rejection
#'   rate of each test with four decimals (text).
power_table <- function(rates, number) {
  part <- rates[rates$table == number, ]
  keys <- unique(part[, c("k", "u")])
  out <- data.frame(k = keys$k, u = keys$u)
  for (test in TEST_NAMES) {
    out[[test]] <- sprintf("%.4f", part$rate[part$test == test])
  }
  out
}
