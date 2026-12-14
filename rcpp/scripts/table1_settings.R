# -----------------------------------------------------------------------------
# File:    rcpp/scripts/table1_settings.R
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328. Table 1.
# Purpose: Table 1 with the Rcpp version: the settings of the size
#          comparison (no test is computed; the same R code in both versions).
# Inputs:  As scripts/table1_settings.R; rcpp/src/ (the C++ code).
# Outputs: As scripts/table1_settings.R, same file names.
# Usage:   Rscript rcpp/scripts/table1_settings.R [--help]
#          Run from the repository root. Options as scripts/table1_settings.R,
#          which this file runs with the C++ functions in place of the R ones.
# Source:  scripts/table1_settings.R.
# -----------------------------------------------------------------------------

source("R/setup.R")
source("rcpp/R/load.R")

run_r_script("table1_settings")
