# -----------------------------------------------------------------------------
# File:    scripts/table3_niel_weise.R
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328. Table 3.
# Purpose: The study data of Niel-Weise et al. (2007), events/total per arm, as the
#          paper prints them.
# Inputs:  data/niel_weise.csv.
# Outputs: results/table3_niel_weise.csv.
# Usage:   Rscript scripts/table3_niel_weise.R [--help]
# Source:  RealData_final.R (2018-02-12).
# -----------------------------------------------------------------------------

source("R/setup.R")

opts <- parse_args()

table <- study_table("niel_weise", read_study_data("niel_weise", PATHS))
write.csv(table, output_file(PATHS$results, "table3_niel_weise.csv"), row.names = FALSE)
print(table, row.names = FALSE)
