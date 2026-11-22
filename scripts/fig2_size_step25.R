# -----------------------------------------------------------------------------
# File:    scripts/fig2_size_step25.R
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328. Figure 2.
# Purpose: Empirical size of the eight tests against C (n2 = C n1) when
#          n11 = 50 and n1i = n1,i-1 + 25 i,
#          for three settings of pi1 and k = 10, 15, 20.
# Inputs:  archive/size/n1-step25_*.csv (stored runs, 10000 replications);
#          with --rerun the runs are computed instead.
# Outputs: figures/Fig2_size_n1-step25.pdf,
#          results/fig2_size_step25.csv (the values plotted); with
#          --rerun also the runs, in archive/size/ of the output folder
#          (results/runs/B<B>/size/ when B is not 10000).
# Usage:   Rscript scripts/fig2_size_step25.R [--rerun] [--B=10000]
#          [--cores=2] [--help]
#          --rerun: compute the nine simulation blocks (seed 8791) instead
#                   of reading the stored runs.
#          --B:     replications per value of C.
#          --cores: blocks computed at the same time.
# Source:  size_fcns.R, size_scenarios.R (2018-05-15).
# -----------------------------------------------------------------------------

source("R/setup.R")

DESIGN <- "step25"

opts <- parse_args(simulation_options())

rates <- simulated_rates("size", DESIGN, opts, PATHS)
plot_data <- size_plot_data(rates)
write_csv(plot_data, output_file(PATHS$results, "fig2_size_step25.csv"))
size_figure(plot_data, output_file(PATHS$figures, "Fig2_size_n1-step25.pdf"))
