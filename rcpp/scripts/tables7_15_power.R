# -----------------------------------------------------------------------------
# File:    rcpp/scripts/tables7_15_power.R
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328. Tables 7 to 15.
# Purpose: Tables 7 to 15 with the Rcpp version: empirical power of the
#          eight tests; with --rerun the blocks are computed by
#          simulate_block() in C++.
# Inputs:  As scripts/tables7_15_power.R; rcpp/src/ (the C++ code).
# Outputs: As scripts/tables7_15_power.R, same file names.
# Usage:   Rscript rcpp/scripts/tables7_15_power.R [--rerun] [--B=10000] [--cores=2]
#          Run from the repository root. Options as scripts/tables7_15_power.R,
#          which this file runs with the C++ functions in place of the R ones.
# Source:  scripts/tables7_15_power.R.
# -----------------------------------------------------------------------------

source("R/setup.R")
source("rcpp/R/load.R")

run_r_script("tables7_15_power")
