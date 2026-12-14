# -----------------------------------------------------------------------------
# File:    checks/benchmark_blocks.R
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328.
# Purpose: Time simulation blocks (simulate_block(), seed 8791), in R or with
#          the C++ functions of rcpp/src/, one after the other on one core.
#          Only the blocks are timed: not the start of R, not the loading of
#          the code.
# Inputs:  rcpp/src/ with rcpp.
# Outputs: One csv line per block on standard output:
#          impl,kind,file,B,seconds. The block itself to <out dir>/<kind>/
#          <file>, as the scripts store it, so that the R and the Rcpp
#          blocks can be compared.
# Usage:   Rscript checks/benchmark_blocks.R r|rcpp <B> <out dir> [one]
#          Run from the repository root, inside `nix develop`. Without
#          `one`: all 54 blocks of the size and the power runs. With `one`:
#          the power block of Table 9 for k = 20 (n1 exponential, pi1 from
#          U(0.005, 0.20)).
# Source:  run_blocks() in R/simulation.R.
# -----------------------------------------------------------------------------

args <- commandArgs(trailingOnly = TRUE)
impl <- args[1]
B <- as.numeric(args[2])
out <- args[3]
one <- length(args) > 3 && args[4] == "one"

source("R/setup.R")
if (impl == "rcpp") source("rcpp/R/load.R")

todo <- rbind(cbind(kind = "size", blocks("size")), cbind(kind = "power", blocks("power")))
if (one) {
  todo <- todo[todo$kind == "power" & todo$design == "exponential" &
                 todo$pi == "uniform_wide" & todo$k == 20, ]
}
for (row in seq_len(nrow(todo))) {
  block <- todo[row, ]
  seconds <- system.time({
    result <- simulate_block(block$kind, block$design, block$pi, block$k, B)
  })[["elapsed"]]
  dir.create(file.path(out, block$kind), showWarnings = FALSE, recursive = TRUE)
  write_csv(result, file.path(out, block$kind, block$file))
  cat(sprintf("%s,%s,%s,%d,%.3f\n", impl, block$kind, block$file, B, seconds))
}
