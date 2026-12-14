#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# File:    checks/check_rcpp.sh
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328.
# Purpose: Build the outputs with the R scripts (scripts/) and with the Rcpp
#          scripts (rcpp/scripts/), time both, and compare the files the two
#          write, byte for byte (checks/compare_rcpp.R).
# Usage:   bash checks/check_rcpp.sh archive|rerun|full <work dir> [RCPP.md]
#          [folder of the comparison tables]
#          Run from the repository root, inside `nix develop`.
#          archive: every script with its defaults: Tables 1 and 3 to 6
#                   computed, Figures 1 to 3 and Tables 7 to 15 from the
#                   stored runs in archive/.
#          rerun:   Figures 1 to 3 and Tables 7 to 15 with --rerun: all 54
#                   simulation blocks recomputed with B (default 100)
#                   replications per grid value, seed 8791.
#          full:    the Rcpp scripts only, with --rerun --B=10000 (the runs
#                   of the paper), for the designs in DESIGNS (default
#                   "fig1": the nine blocks of Figure 1; "all" for every
#                   script); the blocks they write are compared with the
#                   stored runs of R in archive/.
#          The outputs go to <work dir>/<mode>/{r,rcpp}/<script> (mode rerun:
#          <work dir>/rerun-B<B>/...); finished
#          outputs are kept, so an interrupted run continues. The C++ files
#          are compiled first, into <work dir>/compiled (or
#          RISKDIFF_RCPP_CACHE), and the time this takes is recorded apart
#          from the run times. The comparison is written to rcpp_<mode>.csv
#          in the folder given last (checks/ by default), and all modes
#          together to the Markdown file given (checks/RCPP.md by default).
#          CORES (default 2) is passed to the scripts as --cores.
#          Exit status 1 if a comparison fails.
# -----------------------------------------------------------------------------
set -euo pipefail
mode=$1
work=$2
report=${3:-checks/RCPP.md}
tables=${4:-checks}  # folder of rcpp_<mode>.csv
cores=${CORES:-2}
B=${B:-100}
export RISKDIFF_RCPP_CACHE=${RISKDIFF_RCPP_CACHE:-$work/compiled}

simulated="fig1_size_exponential fig2_size_step25 fig3_size_step5 tables7_15_power"
case $mode in
  archive)
    outputs="table1_settings table3_niel_weise table4_hornbuckle table5_pursnani table6_pvalues
$simulated"
    impls="r rcpp" ;;
  rerun)
    outputs=$simulated
    impls="r rcpp" ;;
  full)
    case ${DESIGNS:-fig1} in
      fig1) outputs=fig1_size_exponential ;;
      all) outputs=$simulated ;;
      *) outputs=$DESIGNS ;;
    esac
    B=10000
    impls="rcpp" ;;
  *) echo "mode must be archive, rerun or full" >&2; exit 1 ;;
esac
run=$mode
[ "$mode" = rerun ] && run=rerun-B$B

# Options of the scripts in the given mode.
options() {
  case $mode in
    archive) ;;
    *) echo "--rerun --B=$B --cores=$cores" ;;
  esac
}

# Run a script and record its time.
timed() {
  local impl=$1 name=$2; shift 2
  local dir=$work/$run/$impl/$name
  [ -e "$dir.done" ] && return 0
  rm -rf "$dir"; mkdir -p "$dir"
  local start=$EPOCHREALTIME
  RISKDIFF_OUTPUT=$dir "$@" > "$dir.log" 2>&1 \
    || { echo "$impl $name failed, see $dir.log" >&2; exit 1; }
  awk -v a="$start" -v b="$EPOCHREALTIME" -v c="$cores" \
    'BEGIN { printf "%.1f,%d\n", b - a, c }' > "$dir.done"
  echo "$impl $name: $(cat "$dir.done") (s, cores)"
}

# Compile the C++ files once, so that no script's time includes it.
if [ ! -e "$work/compiled.done" ]; then
  mkdir -p "$work"
  start=$EPOCHREALTIME
  Rscript -e 'source("R/setup.R"); source("rcpp/R/load.R")' > "$work/compiled.log" 2>&1 \
    || { echo "compiling rcpp/src failed, see $work/compiled.log" >&2; exit 1; }
  awk -v a="$start" -v b="$EPOCHREALTIME" 'BEGIN { printf "%.0f\n", b - a }' > "$work/compiled.done"
  echo "compiled rcpp/src: $(cat "$work/compiled.done") s"
fi

for name in $outputs; do
  for impl in $impls; do
    if [ "$impl" = r ]; then
      timed r "$name" Rscript "scripts/$name.R" $(options)
    else
      timed rcpp "$name" Rscript "rcpp/scripts/$name.R" $(options)
    fi
  done
done

status=0
mkdir -p "$tables"
rm -f "$tables/rcpp_$mode.csv"  # may be a read-only copy of the stored table
Rscript checks/compare_rcpp.R "$mode" "$work/$run" "$tables/rcpp_$mode.csv" "$B" $outputs \
  || status=1
for other in archive rerun full; do
  if [ ! -e "$tables/rcpp_$other.csv" ] && [ -e "checks/rcpp_$other.csv" ]; then
    cp "checks/rcpp_$other.csv" "$tables/"
  fi
done
Rscript checks/write_rcpp.R "$tables" "$(cat "$work/compiled.done")" > "$report"
exit $status
