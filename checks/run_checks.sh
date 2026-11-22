#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# File:    checks/run_checks.sh
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328.
# Purpose: Build every table and figure with the default settings of its
#          script, compare each with the paper by code, and write the
#          comparison as Markdown.
# Usage:   bash checks/run_checks.sh [RESULTS.md]
#          Run from the repository root, inside `nix develop`. Outputs go to
#          results/ and figures/ (or under RISKDIFF_OUTPUT). The comparison
#          is written to the file given, checks/RESULTS.md by default. The
#          figures and the power tables are built from the stored runs in
#          archive/; without them they are reported as not built. Exit
#          status 1 if a check fails.
# -----------------------------------------------------------------------------
set -euo pipefail
python=${PYTHON:-python3}  # a Python 3 interpreter (standard library only)
output=${RISKDIFF_OUTPUT:-$(pwd)}
report=${1:-checks/RESULTS.md}

stored() { ls "archive/$1"/*.csv > /dev/null 2>&1; }

for script in scripts/table[1-6]_*.R; do
  Rscript "$script" > /dev/null
done
if stored size; then
  for script in scripts/fig*.R; do Rscript "$script" > /dev/null; done
else
  echo "archive/size has no stored runs: Figures 1 to 3 are not built"
fi
if stored power; then
  Rscript scripts/tables7_15_power.R > /dev/null
else
  echo "archive/power has no stored runs: Tables 7 to 15 are not built"
fi

status=0
"$python" checks/check_tables.py "$output/results" "$output/results/checks" || status=1
"$python" checks/check_figures.py "$output/results" "$output/figures" \
  "$output/results/checks" || status=1
"$python" checks/write_results.py "$output/results/checks" > "$report"
exit $status
