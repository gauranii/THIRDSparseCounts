# -----------------------------------------------------------------------------
# File:    scripts/fig1_size_exponential.R
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328. Figure 1.
# Purpose: Empirical size of the eight tests against C (n2 = C n1) when
#          n1i = 20 x 2^((i - 1) mod 7),
#          for three settings of pi1 and k = 10, 15, 20.
# Inputs:  archive/size/n1-exponential_*.csv (stored runs, 10000 replications);
#          with --rerun the runs are computed instead.
# Outputs: figures/Fig1_size_n1-exponential.pdf,
#          results/fig1_size_exponential.csv (the values plotted); with
#          --rerun also the runs, in archive/size/ of the output folder
#          (results/runs/B<B>/size/ when B is not 10000).
# Usage:   Rscript scripts/fig1_size_exponential.R [--rerun] [--B=10000]
#          [--cores=2] [--help]
#          --rerun: compute the nine simulation blocks (seed 8791) instead
#                   of reading the stored runs.
#          --B:     replications per value of C.
#          --cores: blocks computed at the same time.
# Source:  size_fcns.R, size_scenarios.R (2018-05-15).
# -----------------------------------------------------------------------------

source("R/setup.R")

DESIGN <- "exponential"

opts <- parse_args(simulation_options())

rates <- simulated_rates("size", DESIGN, opts, PATHS)
plot_data <- size_plot_data(rates)
write_csv(plot_data, output_file(PATHS$results, "fig1_size_exponential.csv"))
size_figure(plot_data, output_file(PATHS$figures, "Fig1_size_n1-exponential.pdf"))
