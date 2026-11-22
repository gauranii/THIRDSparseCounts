# -----------------------------------------------------------------------------
# File:    python/scripts/fig2_size_step25.py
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
# Usage:   python python/scripts/fig2_size_step25.py [--rerun] [--B=10000]
#          [--cores=2] [--help]
#          --rerun: compute the nine simulation blocks (seed 8791) instead
#                   of reading the stored runs.
#          --B:     replications per value of C.
#          --cores: blocks computed at the same time.
# Source:  scripts/fig2_size_step25.R.
# -----------------------------------------------------------------------------

import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))

from riskdiff.setup import *  # noqa: E402,F403
from riskdiff.plots import size_figure, size_plot_data  # noqa: E402
from riskdiff.simulation import simulated_rates  # noqa: E402

DESIGN = "step25"

if __name__ == "__main__":
    opts = parse_args(simulation_options())

    rates = simulated_rates("size", DESIGN, opts, PATHS)
    plot_data = size_plot_data(rates)
    write_csv(plot_data, output_file(PATHS["results"], "fig2_size_step25.csv"))
    size_figure(plot_data, output_file(PATHS["figures"], "Fig2_size_n1-step25.pdf"))
