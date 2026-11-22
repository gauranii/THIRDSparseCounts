# -----------------------------------------------------------------------------
# File:    scripts/table1_settings.R
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328. Table 1.
# Purpose: The settings of the size comparison: the three designs of n1 by
#          the three settings of pi1, with the values of k and C, as the
#          simulation code uses them.
# Inputs:  None.
# Outputs: results/table1_settings.csv.
# Usage:   Rscript scripts/table1_settings.R [--help]
# Source:  size_fcns.R, size_scenarios.R (2018-05-15).
# -----------------------------------------------------------------------------

source("R/setup.R")

opts <- parse_args()

table <- settings_table()
write.csv(table, output_file(PATHS$results, "table1_settings.csv"), row.names = FALSE)
print(table, row.names = FALSE)
