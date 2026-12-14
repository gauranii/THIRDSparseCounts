# -----------------------------------------------------------------------------
# File:    rcpp/scripts/table5_pursnani.R
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328. Table 5.
# Purpose: Table 5 with the Rcpp version: the study data of Pursnani et al.
#          (2012) (read from data/; the same R code in both versions).
# Inputs:  As scripts/table5_pursnani.R; rcpp/src/ (the C++ code).
# Outputs: As scripts/table5_pursnani.R, same file names.
# Usage:   Rscript rcpp/scripts/table5_pursnani.R [--help]
#          Run from the repository root. Options as scripts/table5_pursnani.R,
#          which this file runs with the C++ functions in place of the R ones.
# Source:  scripts/table5_pursnani.R.
# -----------------------------------------------------------------------------

source("R/setup.R")
source("rcpp/R/load.R")

run_r_script("table5_pursnani")
