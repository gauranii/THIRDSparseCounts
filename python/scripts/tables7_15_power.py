# -----------------------------------------------------------------------------
# File:    python/scripts/tables7_15_power.py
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
# Usage:   python python/scripts/tables7_15_power.py [--rerun] [--B=10000]
#          [--cores=2] [--help]
#          --rerun: compute the 27 simulation blocks (seed 8791) instead of
#                   reading the stored runs.
#          --B:     replications per value of u.
#          --cores: blocks computed at the same time.
# Source:  scripts/tables7_15_power.R.
# -----------------------------------------------------------------------------

import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))

from riskdiff.setup import *  # noqa: E402,F403
from riskdiff.designs import N1_DESIGNS  # noqa: E402
from riskdiff.simulation import power_table, simulated_rates  # noqa: E402

if __name__ == "__main__":
    opts = parse_args(simulation_options())

    rates = simulated_rates("power", list(N1_DESIGNS), opts, PATHS)
    for number in sorted(rates["table"].unique()):
        table = power_table(rates, number)
        write_csv(table, output_file(PATHS["results"], "table%d_power.csv" % number))
        print("\nTable %d" % number)
        print_table(table)
