# -----------------------------------------------------------------------------
# File:    rcpp/scripts/fig1_size_exponential.R
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328. Figure 1.
# Purpose: Figure 1 with the Rcpp version: empirical size of the eight
#          tests against C, n1i = 20 x 2^((i - 1) mod 7); with --rerun the
#          blocks are computed by simulate_block() in C++.
# Inputs:  As scripts/fig1_size_exponential.R; rcpp/src/ (the C++ code).
# Outputs: As scripts/fig1_size_exponential.R, same file names.
# Usage:   Rscript rcpp/scripts/fig1_size_exponential.R [--rerun] [--B=10000] [--cores=2]
#          Run from the repository root. Options as scripts/fig1_size_exponential.R,
#          which this file runs with the C++ functions in place of the R ones.
# Source:  scripts/fig1_size_exponential.R.
# -----------------------------------------------------------------------------

source("R/setup.R")
source("rcpp/R/load.R")

run_r_script("fig1_size_exponential")
