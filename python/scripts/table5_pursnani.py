# -----------------------------------------------------------------------------
# File:    python/scripts/table5_pursnani.py
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328. Table 5.
# Purpose: The study data of Pursnani et al. (2012), events/total per arm, as the
#          paper prints them.
# Inputs:  data/pursnani.csv.
# Outputs: results/table5_pursnani.csv.
# Usage:   python python/scripts/table5_pursnani.py [--help]
# Source:  scripts/table5_pursnani.R.
# -----------------------------------------------------------------------------

import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))

from riskdiff.setup import *  # noqa: E402,F403
from riskdiff.real_data import read_study_data, study_table  # noqa: E402

if __name__ == "__main__":
    opts = parse_args()

    table = study_table("pursnani", read_study_data("pursnani", PATHS))
    write_csv(table, output_file(PATHS["results"], "table5_pursnani.csv"))
    print_table(table)
