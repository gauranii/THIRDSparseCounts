# -----------------------------------------------------------------------------
# File:    checks/write_rcpp.R
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328.
# Purpose: Write the comparison of the R and the Rcpp version as Markdown
#          (checks/RCPP.md) from the tables of checks/compare_rcpp.R.
# Inputs:  <folder>/rcpp_archive.csv, rcpp_rerun.csv, rcpp_full.csv; a table
#          that does not exist is left out.
# Outputs: Markdown on standard output.
# Usage:   Rscript checks/write_rcpp.R <folder> [seconds to compile] > checks/RCPP.md
# Source:  checks/check_rcpp.sh.
# -----------------------------------------------------------------------------

args <- commandArgs(trailingOnly = TRUE)
folder <- args[1]
compile_seconds <- if (length(args) > 1) args[2] else ""

NAMES <- c(table1_settings = "Table 1", table3_niel_weise = "Table 3",
           table4_hornbuckle = "Table 4", table5_pursnani = "Table 5",
           table6_pvalues = "Table 6", fig1_size_exponential = "Figure 1",
           fig2_size_step25 = "Figure 2", fig3_size_step5 = "Figure 3",
           tables7_15_power = "Tables 7 to 15")

INTRO <- list(
  archive = "## With the defaults of the scripts

Both versions run with the defaults of their scripts, as `nix flake check`
runs them: Tables 1 and 3 to 6 from the data (Table 6 calls `p_values()` in
C++), Figures 1 to 3 and Tables 7 to 15 from the stored runs in `archive/`.
",
  rerun = "## Recomputed by simulation

Both versions run Figures 1 to 3 and Tables 7 to 15 with `--rerun --B=%s`:
all 54 simulation blocks, seed 8791, %s replications per grid value
(`B=%s bash checks/check_rcpp.sh rerun <work dir>`). Compared are the stored
file of every block (rejection counts of the eight tests at each grid
value), the values of each figure, the figures and the tables.
",
  full = "## Full runs of the paper, against the stored runs of R

The Rcpp scripts run with `--rerun --B=10000`, the setting of the paper
(`DESIGNS=all bash checks/check_rcpp.sh full <work dir>`; DESIGNS=fig1 runs
the nine blocks of Figure 1 only). Each block file they write is compared
with the stored run of R in `archive/` (R 4.6.1, seed 8791). R is not run
again here: the stored runs are its output.
")

section <- function(file) {
  rows <- read.csv(file, stringsAsFactors = FALSE)
  mode <- rows$mode[1]
  intro <- if (mode == "rerun") sprintf(INTRO$rerun, rows$B[1], rows$B[1], rows$B[1]) else INTRO[[mode]]
  identical_n <- sum(rows$verdict == "identical")
  time <- function(s) ifelse(is.na(s), "-", sprintf("%.1f", s))
  lines <- c(intro,
             sprintf("%d of %d outputs identical in every byte (%s cores).", identical_n,
                     nrow(rows), rows$cores[1]), "",
             "| Output | Files | csv cells | Not identical | Verdict | R (s) | Rcpp (s) |",
             "|---|---|---|---|---|---|---|",
             sprintf("| %s | %d | %d | %d | %s | %s | %s |", NAMES[rows$output], rows$files,
                     rows$values, rows$not_identical, rows$verdict, time(rows$r_seconds),
                     time(rows$rcpp_seconds)))
  bad <- rows[!is.na(rows$problems) & nzchar(rows$problems), ]
  if (nrow(bad) > 0) {
    lines <- c(lines, "", "Differences:", "",
               sprintf("- %s: %s", NAMES[bad$output], bad$problems))
  }
  paste(c(lines, ""), collapse = "\n")
}

compiling <- if (nzchar(compile_seconds)) {
  sprintf("\nCompiling the C++ files took %s s, once; the Rcpp times are those of\nthe scripts with the compiled files in place.", compile_seconds)
} else ""

cat(sprintf("# R and Rcpp

Written by `checks/check_rcpp.sh`: the outputs of the R scripts (`scripts/`)
and of the Rcpp scripts (`rcpp/scripts/`) compared by code
(`checks/compare_rcpp.R`). Every file is compared byte for byte: every csv
file under `results/` and `archive/`, and the printed tables. The pdf files
of the figures are compared byte for byte too, except the two lines that hold
the time the file was made (`/CreationDate`, `/ModDate`), which differ between
any two runs, also of the same version. \"csv cells\" counts the compared
cells. Times are wall-clock seconds on an 8 core Apple M2 laptop.%s

The Rcpp scripts run the R scripts with the C++ functions of `rcpp/src/` in
place of the R functions of the same names: `p_values()` (the eight tests)
and `simulate_block()` (the simulation loop: the draws, the eight tests and
the rejection counts). The C++ code draws from R's random number generator in
the order of the R code. Storing and reading the runs, the figures and the
tables are made by the same R code in both versions.

The tests in `rcpp/tests/` (also run by `nix flake check`) call both C++
functions and their R functions with the same arguments under the same seed
and expect identical values and the same state of the random number
generator afterwards: `p_values()` on tables worked out by hand, edge cases,
the three data sets and 5000 random tables; `simulate_block()` on all 54
blocks.

", compiling))
for (mode in c("archive", "rerun", "full")) {
  file <- file.path(folder, sprintf("rcpp_%s.csv", mode))
  if (file.exists(file)) cat(section(file), "\n", sep = "")
}
