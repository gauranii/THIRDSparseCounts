# R and Rcpp

Written by `checks/check_rcpp.sh`: the outputs of the R scripts (`scripts/`)
and of the Rcpp scripts (`rcpp/scripts/`) compared by code
(`checks/compare_rcpp.R`). Every file is compared byte for byte: every csv
file under `results/` and `archive/`, and the printed tables. The pdf files
of the figures are compared byte for byte too, except the two lines that hold
the time the file was made (`/CreationDate`, `/ModDate`), which differ between
any two runs, also of the same version. "csv cells" counts the compared
cells. Times are wall-clock seconds on an 8 core Apple M2 laptop.
Compiling the C++ files took 11 s, once; the Rcpp times are those of
the scripts with the compiled files in place.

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

## With the defaults of the scripts

Both versions run with the defaults of their scripts, as `nix flake check`
runs them: Tables 1 and 3 to 6 from the data (Table 6 calls `p_values()` in
C++), Figures 1 to 3 and Tables 7 to 15 from the stored runs in `archive/`.

9 of 9 outputs identical in every byte (4 cores).

| Output | Files | csv cells | Not identical | Verdict | R (s) | Rcpp (s) |
|---|---|---|---|---|---|---|
| Table 1 | 1 | 87 | 0 | identical | 1.3 | 1.3 |
| Table 3 | 1 | 57 | 0 | identical | 1.3 | 1.4 |
| Table 4 | 1 | 24 | 0 | identical | 1.2 | 1.3 |
| Table 5 | 1 | 30 | 0 | identical | 1.2 | 1.4 |
| Table 6 | 1 | 36 | 0 | identical | 1.5 | 1.4 |
| Figure 1 | 2 | 4085 | 0 | identical | 2.1 | 2.1 |
| Figure 2 | 2 | 4085 | 0 | identical | 2.0 | 2.2 |
| Figure 3 | 2 | 4085 | 0 | identical | 2.1 | 2.2 |
| Tables 7 to 15 | 9 | 2790 | 0 | identical | 1.4 | 1.5 |

## Recomputed by simulation

Both versions run Figures 1 to 3 and Tables 7 to 15 with `--rerun --B=200`:
all 54 simulation blocks, seed 8791, 200 replications per grid value
(`B=200 bash checks/check_rcpp.sh rerun <work dir>`). Compared are the stored
file of every block (rejection counts of the eight tests at each grid
value), the values of each figure, the figures and the tables.

4 of 4 outputs identical in every byte (4 cores).

| Output | Files | csv cells | Not identical | Verdict | R (s) | Rcpp (s) |
|---|---|---|---|---|---|---|
| Figure 1 | 11 | 5174 | 0 | identical | 14.4 | 2.6 |
| Figure 2 | 11 | 5174 | 0 | identical | 14.1 | 2.5 |
| Figure 3 | 11 | 5174 | 0 | identical | 15.2 | 2.6 |
| Tables 7 to 15 | 36 | 6057 | 0 | identical | 35.9 | 2.1 |

## Full runs of the paper, against the stored runs of R

The Rcpp scripts run with `--rerun --B=10000`, the setting of the paper
(`DESIGNS=all bash checks/check_rcpp.sh full <work dir>`; DESIGNS=fig1 runs
the nine blocks of Figure 1 only). Each block file they write is compared
with the stored run of R in `archive/` (R 4.6.1, seed 8791). R is not run
again here: the stored runs are its output.

4 of 4 outputs identical in every byte (8 cores).

| Output | Files | csv cells | Not identical | Verdict | R (s) | Rcpp (s) |
|---|---|---|---|---|---|---|
| Figure 1 | 9 | 1089 | 0 | identical | - | 8.5 |
| Figure 2 | 9 | 1089 | 0 | identical | - | 8.3 |
| Figure 3 | 9 | 1089 | 0 | identical | - | 8.3 |
| Tables 7 to 15 | 27 | 3267 | 0 | identical | - | 16.1 |

