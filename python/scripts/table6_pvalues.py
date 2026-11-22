# -----------------------------------------------------------------------------
# File:    python/scripts/table6_pvalues.py
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328. Table 6.
# Purpose: P-values of the eight tests of homogeneity of risk differences on
#          the three meta-analyses.
# Inputs:  data/niel_weise.csv, data/hornbuckle.csv, data/pursnani.csv.
# Outputs: results/table6_pvalues.csv.
# Usage:   python python/scripts/table6_pvalues.py [--help]
# Source:  scripts/table6_pvalues.R.
# -----------------------------------------------------------------------------

import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))

from riskdiff.setup import *  # noqa: E402,F403
from riskdiff.real_data import table6_pvalues  # noqa: E402

if __name__ == "__main__":
    opts = parse_args()

    table = table6_pvalues(PATHS)
    write_csv(table, output_file(PATHS["results"], "table6_pvalues.csv"))
    print_table(table)
