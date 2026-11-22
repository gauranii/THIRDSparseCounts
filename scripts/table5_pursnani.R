# -----------------------------------------------------------------------------
# File:    scripts/table5_pursnani.R
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328. Table 5.
# Purpose: The study data of Pursnani et al. (2012), events/total per arm, as the
#          paper prints them.
# Inputs:  data/pursnani.csv.
# Outputs: results/table5_pursnani.csv.
# Usage:   Rscript scripts/table5_pursnani.R [--help]
# Source:  RealData_final.R (2018-02-12).
# -----------------------------------------------------------------------------

source("R/setup.R")

opts <- parse_args()

table <- study_table("pursnani", read_study_data("pursnani", PATHS))
write.csv(table, output_file(PATHS$results, "table5_pursnani.csv"), row.names = FALSE)
print(table, row.names = FALSE)
