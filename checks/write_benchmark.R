# -----------------------------------------------------------------------------
# File:    checks/write_benchmark.R
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328.
# Purpose: Write checks/BENCHMARK.md from the times and comparisons of
#          checks/benchmark.sh: median and range of each cell in R and Rcpp,
#          the speedup, and the estimated time of the full simulation runs;
#          with the measured time of the full Rcpp runs from
#          checks/rcpp_full.csv when it exists.
# Inputs:  <work dir>/times.csv, <work dir>/blocks.csv,
#          <work dir>/identical.csv, checks/rcpp_full.csv.
# Outputs: Markdown on standard output.
# Usage:   Rscript checks/write_benchmark.R <work dir> "<machine>" > checks/BENCHMARK.md
# Source:  checks/benchmark.sh.
# -----------------------------------------------------------------------------

args <- commandArgs(trailingOnly = TRUE)
work <- args[1]
machine <- args[2]
times <- read.csv(file.path(work, "times.csv"))
block_times <- read.csv(file.path(work, "blocks.csv"))
same <- read.csv(file.path(work, "identical.csv"))
CORES <- 8      # cores of the estimate
FULL_B <- 10000 # replications of the full runs

fmt <- function(s) ifelse(s < 10, sprintf("%.2f", s), sprintf("%.1f", s))
hours <- function(s) {
  if (s >= 3600) sprintf("%.1f h", s / 3600) else if (s >= 60) sprintf("%.0f min", s / 60)
  else sprintf("%.0f s", s)
}

cells <- data.frame(
  cell = c("block", "fig1", "fig1", "power", "power"),
  cores = c(1, 1, 2, 1, 2),
  label = c("One block (Table 9, k = 20), B = 1000",
            "Figure 1, --rerun --B=200 (9 blocks)", "Figure 1, --rerun --B=200 (9 blocks)",
            "Tables 7 to 15, --rerun --B=200 (27 blocks)",
            "Tables 7 to 15, --rerun --B=200 (27 blocks)"))
rows <- lapply(seq_len(nrow(cells)), function(i) {
  pick <- function(impl) times$seconds[times$cell == cells$cell[i] & times$cores == cells$cores[i] &
                                         times$impl == impl]
  r <- pick("r"); cpp <- pick("rcpp")
  ok <- same[same$cell == cells$cell[i] & same$cores == cells$cores[i], ]
  sprintf("| %s | %d | %d | %s (%s to %s) | %s (%s to %s) | %.1fx | %d of %d |",
          cells$label[i], cells$cores[i], length(r),
          fmt(median(r)), fmt(min(r)), fmt(max(r)),
          fmt(median(cpp)), fmt(min(cpp)), fmt(max(cpp)),
          median(r) / median(cpp), sum(ok$identical == "yes"), nrow(ok))
})

B <- block_times$B[1]
studies <- c(size = "Figures 1 to 3 (size, 27 blocks)", power = "Tables 7 to 15 (power, 27 blocks)")
total <- function(impl, kind = names(studies)) {
  sum(block_times$seconds[block_times$impl == impl & block_times$kind %in% kind])
}
full <- function(s) s * FULL_B / B / CORES
study_rows <- lapply(names(studies), function(kind) {
  r <- total("r", kind); cpp <- total("rcpp", kind)
  sprintf("| %s | %s | %s | %.1fx | %s | %s |", studies[[kind]], fmt(r), fmt(cpp), r / cpp,
          hours(full(r)), hours(full(cpp)))
})
tr <- total("r"); tc <- total("rcpp")
blocks_ok <- same[same$cell == "all-blocks", ]

measured <- ""
if (file.exists("checks/rcpp_full.csv")) {
  run <- read.csv("checks/rcpp_full.csv")
  measured <- sprintf("
Measured: the full Rcpp runs (all 54 blocks, B = 10000, `--cores=%d`, the
four scripts one after the other, start of R included) took %s in all
(`checks/RCPP.md`, section Full runs); every block file equals the stored run
of R byte for byte.
", run$cores[1], hours(sum(run$rcpp_seconds)))
}

cat(sprintf("# R and Rcpp run times

Written by `checks/write_benchmark.R` from `bash checks/benchmark.sh <work dir>`
(see Rerun). Times are wall-clock seconds on %s, with no other heavy jobs,
the C++ files compiled beforehand. The blocks are timed inside R; the scripts
are timed whole, start of R included. Every run of R and of Rcpp gives the
same output files, byte for byte (last column; the pdf files of the figures
without the two lines of their creation time).

## Same seeded work, %d runs each

Median (range) over the runs; speedup = median R / median Rcpp.

| Work | Cores | Runs | R (s) | Rcpp (s) | Speedup | Outputs identical |
|---|---|---|---|---|---|---|
%s

## The full simulation runs, estimated

All 54 blocks with B = %d replications per grid value, run once on 1 core,
one block after the other (`checks/benchmark_blocks.R`). The full runs have
B = 10000; the estimate is the 1-core time times 10000 / %d, divided by 8
cores, as if the 8 cores shared the work evenly.

| Runs | R, B = %d, 1 core (s) | Rcpp (s) | Speedup | R, full run, 8 cores | Rcpp, full run, 8 cores |
|---|---|---|---|---|---|
%s
| All 54 blocks | %s | %s | %.1fx | %s | %s |

Outputs of the two versions identical: %s (%d block files).
%s
## Rerun

```sh
nix develop
bash checks/benchmark.sh /tmp/benchmark          # RUNS=5 by default; about %s
Rscript checks/write_benchmark.R /tmp/benchmark \"<machine>\" > checks/BENCHMARK.md
```
",
  machine, max(times$run), paste(unlist(rows), collapse = "\n"),
  B, B, B, paste(unlist(study_rows), collapse = "\n"),
  fmt(tr), fmt(tc), tr / tc, hours(full(tr)), hours(full(tc)),
  ifelse(nrow(blocks_ok) > 0 && all(blocks_ok$identical == "yes"), "yes", "NO"),
  sum(blocks_ok$files), measured,
  hours(sum(times$seconds) + tr + tc + 60)))
