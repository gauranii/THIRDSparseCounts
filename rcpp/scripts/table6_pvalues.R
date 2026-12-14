# -----------------------------------------------------------------------------
# File:    rcpp/scripts/table6_pvalues.R
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328. Table 6.
# Purpose: Table 6 with the Rcpp version: p-values of the eight tests on
#          the three data sets, computed by p_values() in C++.
# Inputs:  As scripts/table6_pvalues.R; rcpp/src/ (the C++ code).
# Outputs: As scripts/table6_pvalues.R, same file names.
# Usage:   Rscript rcpp/scripts/table6_pvalues.R [--help]
#          Run from the repository root. Options as scripts/table6_pvalues.R,
#          which this file runs with the C++ functions in place of the R ones.
# Source:  scripts/table6_pvalues.R.
# -----------------------------------------------------------------------------

source("R/setup.R")
source("rcpp/R/load.R")

run_r_script("table6_pvalues")
