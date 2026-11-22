#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# File:    checks/check_python.sh
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328.
# Purpose: Build the outputs with the R scripts (scripts/) and with the
#          Python scripts (python/scripts/) and compare the files the two
#          write, byte for byte (checks/check_python.py):
#            tables   Tables 1 and 3 to 6;
#            rerun    all 54 simulation blocks recomputed with B
#                     replications per grid value under the seed of the
#                     paper (the rejection counts of every block, the values
#                     of Figures 1 to 3 and Tables 7 to 15);
#            archive  Figures 1 to 3 and Tables 7 to 15 from the stored
#                     runs, when archive/ has them.
# Usage:   bash checks/check_python.sh <work dir> [PYTHON.md]
#          Run from the repository root, inside `nix develop`. The outputs
#          go to <work dir>/{r,python}/{tables,rerun,archive}; the
#          comparison is written to the Markdown file given (checks/PYTHON.md
#          by default). B (default 100) and CORES (default 2) set the rerun.
#          Exit status 1 if a comparison fails.
# -----------------------------------------------------------------------------
set -euo pipefail
work=$1
report=${2:-checks/PYTHON.md}
B=${B:-100}
cores=${CORES:-2}

tables="table1_settings table3_niel_weise table4_hornbuckle table5_pursnani table6_pvalues"
simulated="fig1_size_exponential fig2_size_step25 fig3_size_step5 tables7_15_power"

stored() { ls "archive/$1"/*.csv > /dev/null 2>&1; }

# Run one script in both languages: part, script name, options.
both() {
  local part=$1 name=$2; shift 2
  mkdir -p "$work/r/$part" "$work/python/$part"
  RISKDIFF_OUTPUT=$work/r/$part Rscript "scripts/$name.R" "$@" > "$work/r/$part/$name.log"
  RISKDIFF_OUTPUT=$work/python/$part python "python/scripts/$name.py" "$@" \
    > "$work/python/$part/$name.log"
  echo "built $name ($part)"
}

for name in $tables; do both tables "$name"; done
for name in $simulated; do both rerun "$name" --rerun --B="$B" --cores="$cores"; done
if stored size; then
  for name in fig1_size_exponential fig2_size_step25 fig3_size_step5; do both archive "$name"; done
fi
if stored power; then both archive tables7_15_power; fi

python checks/check_python.py "$work/r" "$work/python" "$B" > "$report"
