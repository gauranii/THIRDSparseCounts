# -----------------------------------------------------------------------------
# File:    rcpp/scripts/fig3_size_step5.R
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328. Figure 3.
# Purpose: Figure 3 with the Rcpp version: empirical size of the eight
#          tests against C, n1i = n1,i-1 + 5 i; with --rerun the blocks are
#          computed by simulate_block() in C++.
# Inputs:  As scripts/fig3_size_step5.R; rcpp/src/ (the C++ code).
# Outputs: As scripts/fig3_size_step5.R, same file names.
# Usage:   Rscript rcpp/scripts/fig3_size_step5.R [--rerun] [--B=10000] [--cores=2]
#          Run from the repository root. Options as scripts/fig3_size_step5.R,
#          which this file runs with the C++ functions in place of the R ones.
# Source:  scripts/fig3_size_step5.R.
# -----------------------------------------------------------------------------

source("R/setup.R")
source("rcpp/R/load.R")

run_r_script("fig3_size_step5")
