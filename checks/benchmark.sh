#!/usr/bin/env bash
# -----------------------------------------------------------------------------
# File:    checks/benchmark.sh
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328.
# Purpose: Time the R code against the Rcpp code on the same seeded work and
#          check that both give the same outputs:
#          block   one simulation block (Table 9, k = 20) with B = 1000,
#                  1 core (checks/benchmark_blocks.R);
#          fig1    Figure 1 with --rerun --B=200 (nine blocks), 1 and 2 cores;
#          power   Tables 7 to 15 with --rerun --B=200 (27 blocks), 1 and 2
#                  cores;
#          each RUNS times (default 5), R and Rcpp in turn. Then, once and on
#          1 core, all 54 blocks with B = BLOCKS_B (default 200) replications,
#          from which the time of the full runs (B = 10000) is estimated.
# Outputs: <work dir>/times.csv (one line per timed run),
#          <work dir>/blocks.csv (one line per block of the estimate) and
#          <work dir>/identical.csv (one line per comparison of an R output
#          with the Rcpp output of the same run); checks/write_benchmark.R
#          turns them into checks/BENCHMARK.md.
# Usage:   bash checks/benchmark.sh <work dir>
#          Run from the repository root, inside `nix develop`, on a machine
#          with no other jobs. RUNS sets the runs per cell. Finished runs are
#          kept, so an interrupted benchmark continues.
#          Exit status 1 if an R output and its Rcpp output differ.
# -----------------------------------------------------------------------------
set -euo pipefail
work=$1
runs=${RUNS:-5}
blocks_b=${BLOCKS_B:-200}
export RISKDIFF_RCPP_CACHE=$work/compiled
mkdir -p "$work"
times=$work/times.csv
same=$work/identical.csv
[ -e "$times" ] || echo "cell,impl,cores,run,seconds" > "$times"
[ -e "$same" ] || echo "cell,cores,run,files,identical" > "$same"
[ -e "$work/blocks.csv" ] || echo "impl,kind,file,B,seconds" > "$work/blocks.csv"

# Compile the C++ files once, so that no time below includes it.
if [ ! -e "$work/compiled.done" ]; then
  Rscript -e 'source("R/setup.R"); source("rcpp/R/load.R")' > "$work/compiled.log" 2>&1
  touch "$work/compiled.done"
fi

script() {  # script <impl> <name>
  if [ "$1" = r ]; then echo "scripts/$2.R"; else echo "rcpp/scripts/$2.R"; fi
}

# Run one cell once with one implementation, unless already done.
run_cell() {  # run_cell <cell> <impl> <cores> <run>
  local cell=$1 impl=$2 cores=$3 run=$4
  local dir=$work/$cell/$impl-c$cores-run$run
  [ -e "$dir.done" ] && return 0
  rm -rf "$dir"; mkdir -p "$dir"
  local start=$EPOCHREALTIME seconds=
  case $cell in
    block)
      seconds=$(Rscript checks/benchmark_blocks.R "$impl" 1000 "$dir" one | cut -d, -f5) ;;
    fig1)
      RISKDIFF_OUTPUT=$dir Rscript "$(script "$impl" fig1_size_exponential)" \
        --rerun --B=200 --cores="$cores" > "$dir.log" 2>&1 ;;
    power)
      RISKDIFF_OUTPUT=$dir Rscript "$(script "$impl" tables7_15_power)" \
        --rerun --B=200 --cores="$cores" > "$dir.log" 2>&1 ;;
  esac
  [ -n "$seconds" ] || seconds=$(awk -v a="$start" -v b="$EPOCHREALTIME" 'BEGIN { printf "%.3f", b - a }')
  echo "$cell,$impl,$cores,$run,$seconds" >> "$times"
  touch "$dir.done"
  echo "$cell $impl cores=$cores run=$run: $seconds s"
}

# Compare the R output of a run with its Rcpp output, file by file and byte
# by byte (the figures without the two lines of their creation time).
compare() {  # compare <cell> <cores> <run>
  local a=$work/$1/r-c$2-run$3 b=$work/$1/rcpp-c$2-run$3 files ok=yes
  grep -q "^$1,$2,$3," "$same" && return 0
  files=$( (cd "$a" && find . -type f | sort) )
  [ "$files" = "$( (cd "$b" && find . -type f | sort) )" ] || ok=no
  diff -r --text -I '^/CreationDate (D:' -I '^/ModDate (D:' "$a" "$b" > /dev/null || ok=no
  echo "$1,$2,$3,$(echo "$files" | wc -l | tr -d ' '),$ok" >> "$same"
}

for run in $(seq 1 "$runs"); do
  for impl in r rcpp; do run_cell block "$impl" 1 "$run"; done
  compare block 1 "$run"
  for cores in 1 2; do
    for cell in fig1 power; do
      for impl in r rcpp; do run_cell "$cell" "$impl" "$cores" "$run"; done
      compare "$cell" "$cores" "$run"
    done
  done
done

# All 54 blocks, 1 core, for the estimate of the full runs.
for impl in r rcpp; do
  dir=$work/all-blocks/$impl
  [ -e "$dir.done" ] && continue
  rm -rf "$dir"; mkdir -p "$dir"
  Rscript checks/benchmark_blocks.R "$impl" "$blocks_b" "$dir" >> "$work/blocks.csv"
  touch "$dir.done"
  echo "all blocks $impl: done"
done
if ! grep -q "^all-blocks," "$same"; then
  files=$(cd "$work/all-blocks/r" && find . -type f | wc -l | tr -d ' ')
  ok=yes; diff -r -q "$work/all-blocks/r" "$work/all-blocks/rcpp" > /dev/null || ok=no
  echo "all-blocks,1,1,$files,$ok" >> "$same"
fi

! grep -q ",no$" "$same"
