# -----------------------------------------------------------------------------
# File:    python/scripts/table4_hornbuckle.py
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328. Table 4.
# Purpose: The study data of Hornbuckle et al. (2000), events/total per arm, as the
#          paper prints them.
# Inputs:  data/hornbuckle.csv.
# Outputs: results/table4_hornbuckle.csv.
# Usage:   python python/scripts/table4_hornbuckle.py [--help]
# Source:  scripts/table4_hornbuckle.R.
# -----------------------------------------------------------------------------

import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))

from riskdiff.setup import *  # noqa: E402,F403
from riskdiff.real_data import read_study_data, study_table  # noqa: E402

if __name__ == "__main__":
    opts = parse_args()

    table = study_table("hornbuckle", read_study_data("hornbuckle", PATHS))
    write_csv(table, output_file(PATHS["results"], "table4_hornbuckle.csv"))
    print_table(table)
