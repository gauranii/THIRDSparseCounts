# -----------------------------------------------------------------------------
# File:    python/scripts/table1_settings.py
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328. Table 1.
# Purpose: The settings of the size comparison: the three designs of n1 by
#          the three settings of pi1, with the values of k and C, as the
#          simulation code uses them.
# Inputs:  None.
# Outputs: results/table1_settings.csv.
# Usage:   python python/scripts/table1_settings.py [--help]
# Source:  scripts/table1_settings.R.
# -----------------------------------------------------------------------------

import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))

from riskdiff.setup import *  # noqa: E402,F403
from riskdiff.designs import settings_table  # noqa: E402

if __name__ == "__main__":
    opts = parse_args()

    table = settings_table()
    write_csv(table, output_file(PATHS["results"], "table1_settings.csv"))
    print_table(table)
