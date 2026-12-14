# -----------------------------------------------------------------------------
# File:    rcpp/scripts/table4_hornbuckle.R
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328. Table 4.
# Purpose: Table 4 with the Rcpp version: the study data of Hornbuckle et
#          al. (2000) (read from data/; the same R code in both versions).
# Inputs:  As scripts/table4_hornbuckle.R; rcpp/src/ (the C++ code).
# Outputs: As scripts/table4_hornbuckle.R, same file names.
# Usage:   Rscript rcpp/scripts/table4_hornbuckle.R [--help]
#          Run from the repository root. Options as scripts/table4_hornbuckle.R,
#          which this file runs with the C++ functions in place of the R ones.
# Source:  scripts/table4_hornbuckle.R.
# -----------------------------------------------------------------------------

source("R/setup.R")
source("rcpp/R/load.R")

run_r_script("table4_hornbuckle")
