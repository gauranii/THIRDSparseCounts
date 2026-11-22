# -----------------------------------------------------------------------------
# File:    scripts/table6_pvalues.R
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328. Table 6.
# Purpose: P-values of the eight tests of homogeneity of risk differences on
#          the three meta-analyses.
# Inputs:  data/niel_weise.csv, data/hornbuckle.csv, data/pursnani.csv.
# Outputs: results/table6_pvalues.csv.
# Usage:   Rscript scripts/table6_pvalues.R [--help]
# Source:  RealData_final.R (2018-02-12).
# -----------------------------------------------------------------------------

source("R/setup.R")

opts <- parse_args()

table <- table6_pvalues(PATHS)
write.csv(table, output_file(PATHS$results, "table6_pvalues.csv"), row.names = FALSE)
print(table, row.names = FALSE)
