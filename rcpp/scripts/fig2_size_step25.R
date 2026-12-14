# -----------------------------------------------------------------------------
# File:    rcpp/scripts/fig2_size_step25.R
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328. Figure 2.
# Purpose: Figure 2 with the Rcpp version: empirical size of the eight
#          tests against C, n1i = n1,i-1 + 25 i; with --rerun the blocks are
#          computed by simulate_block() in C++.
# Inputs:  As scripts/fig2_size_step25.R; rcpp/src/ (the C++ code).
# Outputs: As scripts/fig2_size_step25.R, same file names.
# Usage:   Rscript rcpp/scripts/fig2_size_step25.R [--rerun] [--B=10000] [--cores=2]
#          Run from the repository root. Options as scripts/fig2_size_step25.R,
#          which this file runs with the C++ functions in place of the R ones.
# Source:  scripts/fig2_size_step25.R.
# -----------------------------------------------------------------------------

source("R/setup.R")
source("rcpp/R/load.R")

run_r_script("fig2_size_step25")
