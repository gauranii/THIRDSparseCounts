# -----------------------------------------------------------------------------
# File:    rcpp/scripts/table3_niel_weise.R
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328. Table 3.
# Purpose: Table 3 with the Rcpp version: the study data of Niel-Weise et
#          al. (2007) (read from data/; the same R code in both versions).
# Inputs:  As scripts/table3_niel_weise.R; rcpp/src/ (the C++ code).
# Outputs: As scripts/table3_niel_weise.R, same file names.
# Usage:   Rscript rcpp/scripts/table3_niel_weise.R [--help]
#          Run from the repository root. Options as scripts/table3_niel_weise.R,
#          which this file runs with the C++ functions in place of the R ones.
# Source:  scripts/table3_niel_weise.R.
# -----------------------------------------------------------------------------

source("R/setup.R")
source("rcpp/R/load.R")

run_r_script("table3_niel_weise")
