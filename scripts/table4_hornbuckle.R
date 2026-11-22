# -----------------------------------------------------------------------------
# File:    scripts/table4_hornbuckle.R
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328. Table 4.
# Purpose: The study data of Hornbuckle et al. (2000), events/total per arm, as the
#          paper prints them.
# Inputs:  data/hornbuckle.csv.
# Outputs: results/table4_hornbuckle.csv.
# Usage:   Rscript scripts/table4_hornbuckle.R [--help]
# Source:  RealData_final.R (2018-02-12).
# -----------------------------------------------------------------------------

source("R/setup.R")

opts <- parse_args()

table <- study_table("hornbuckle", read_study_data("hornbuckle", PATHS))
write.csv(table, output_file(PATHS$results, "table4_hornbuckle.csv"), row.names = FALSE)
print(table, row.names = FALSE)
