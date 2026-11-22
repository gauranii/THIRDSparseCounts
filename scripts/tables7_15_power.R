# -----------------------------------------------------------------------------
# File:    scripts/tables7_15_power.R
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328. Tables 7 to 15.
# Purpose: Empirical power of the eight tests when the risk differences are
#          equally spaced from -0.005 to u, for ten values of u from 0.05 to
#          0.10, n2 = n1 and k = 10, 15, 20: one table per design of n1 and
#          setting of pi1.
# Inputs:  archive/power/*.csv (stored runs, 10000 replications); with
#          --rerun the runs are computed instead.
# Outputs: results/table7_power.csv to results/table15_power.csv; with
#          --rerun also the runs, in archive/power/ of the output folder
#          (results/runs/B<B>/power/ when B is not 10000).
# Usage:   Rscript scripts/tables7_15_power.R [--rerun] [--B=10000] [--cores=2] [--help]
#          --rerun: compute the 27 simulation blocks (seed 8791) instead of
#                   reading the stored runs.
#          --B:     replications per value of u.
#          --cores: blocks computed at the same time.
# Source:  power_fcns.R, power_scenarios.R (2018-05-15).
# -----------------------------------------------------------------------------

source("R/setup.R")

opts <- parse_args(simulation_options())

rates <- simulated_rates("power", names(N1_DESIGNS), opts, PATHS)
for (number in sort(unique(rates$table))) {
  table <- power_table(rates, number)
  write.csv(table, output_file(PATHS$results, sprintf("table%d_power.csv", number)),
            row.names = FALSE)
  cat(sprintf("\nTable %d\n", number))
  print(table, row.names = FALSE)
}
