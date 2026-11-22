# -----------------------------------------------------------------------------
# File:    python/scripts/table3_niel_weise.py
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328. Table 3.
# Purpose: The study data of Niel-Weise et al. (2007), events/total per arm, as the
#          paper prints them.
# Inputs:  data/niel_weise.csv.
# Outputs: results/table3_niel_weise.csv.
# Usage:   python python/scripts/table3_niel_weise.py [--help]
# Source:  scripts/table3_niel_weise.R.
# -----------------------------------------------------------------------------

import os
import sys

sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))

from riskdiff.setup import *  # noqa: E402,F403
from riskdiff.real_data import read_study_data, study_table  # noqa: E402

if __name__ == "__main__":
    opts = parse_args()

    table = study_table("niel_weise", read_study_data("niel_weise", PATHS))
    write_csv(table, output_file(PATHS["results"], "table3_niel_weise.csv"))
    print_table(table)
