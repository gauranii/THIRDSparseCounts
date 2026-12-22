# THIRDSparseCounts: <ins>T</ins>esting for <ins>H</ins>omogeneity <ins>I</ins>nvolving <ins>R</ins>isk <ins>D</ins>ifferences with Sparse Counts

Code for

> Park, J. and Gauran, I. I. (2019). Testing the homogeneity of risk
> differences with sparse count data. *Statistics* 53(6):1306-1328.
> [doi.org/10.1080/02331888.2019.1675162](https://doi.org/10.1080/02331888.2019.1675162)

## The method

A meta-analysis of k two-arm studies with binary outcomes asks whether the
risk difference is the same in every study. When events are rare and the
arms are unbalanced, the usual weighted least squares tests no longer keep
their level. The test of the paper, Tnew, takes the weighted sum of squared
deviations of the study risk differences from their weighted mean, subtracts
an unbiased estimate of its mean under homogeneity, divides by an estimate of
its standard deviation built from unbiased estimators of the binomial
moments, and compares the result with the standard normal distribution. The
paper compares it with seven tests: QWLS, ZWLS, ZLWLS (Lui and Kelly), ZWLSR,
ZV, ZK (Lipsitz et al.) and Qs (Zhang et al.).

## What this repository does

It rebuilds the tables and figures of the paper that come from code and
checks each one against the paper. The code exists twice, in R (`R/`,
`scripts/`) and in Python (`python/`); the Python version draws the same
random numbers as R and gives the same numbers. A third version, `rcpp/`, is
the R code with its simulation loop written in C++ (see Rcpp version); it
gives the same numbers as R too (`checks/RCPP.md`). A Nix flake pins R,
Python and every package.

## Running

With [Nix](https://nixos.org) (flakes enabled), from the repository root:

```sh
nix run .#table6        # one output: table1, table3 to table6, fig1 to fig3, tables7-15
nix run .#all           # every output, in R
nix run .#py-table6     # the same output from the Python code (py-all for every one)
nix run .#rcpp-table6   # the same output from the Rcpp code (rcpp-all for every one)
nix flake check         # build everything, compare with the paper and R with Python and Rcpp, run the tests
nix run .#test          # unit tests of the R, the Rcpp and the Python code
nix run .#help          # every command
```

Tables go to `results/` (csv) and figures to `figures/` (pdf). The figures
and the power tables read the stored simulation runs in `archive/`; add
`-- --rerun` to compute them again (seed 8791, 10000 replications,
`--cores=2` blocks at a time; `--B=200` for a short run). Every command takes
`-- --help`.

## Outputs

| Output | Script (`scripts/*.R`, `python/scripts/*.py`) | Input | Computed from | Check |
|---|---|---|---|---|
| Table 1, simulation settings | `table1_settings` | none | the settings in the code | unit tests |
| Table 2, summary of the simulations | none (text) | | | |
| Table 3, Niël-Weise et al. data | `table3_niel_weise` | `data/niel_weise.csv` | data | 36 cells against the paper |
| Table 4, Hornbuckle et al. data | `table4_hornbuckle` | `data/hornbuckle.csv` | data | 14 cells against the paper |
| Table 5, Pursnani et al. data | `table5_pursnani` | `data/pursnani.csv` | data | 18 cells against the paper |
| Table 6, p-values of the eight tests | `table6_pvalues` | `data/*.csv` | data, recomputed | 24 cells against the paper |
| Figure 1, size, n1i = 20 x 2^((i - 1) mod 7) | `fig1_size_exponential` | `archive/size/n1-exponential_*.csv` | stored runs (`--rerun` recomputes) | 720 points against the values plotted in the figures of the paper |
| Figure 2, size, n1i = n1,i-1 + 25 i | `fig2_size_step25` | `archive/size/n1-step25_*.csv` | stored runs (`--rerun` recomputes) | 720 points against the values plotted in the figures of the paper |
| Figure 3, size, n1i = n1,i-1 + 5 i | `fig3_size_step5` | `archive/size/n1-step5_*.csv` | stored runs (`--rerun` recomputes) | 720 points against the values plotted in the figures of the paper |
| Tables 7 to 15, power (online supplement) | `tables7_15_power` | `archive/power/*.csv` | stored runs (`--rerun` recomputes) | 240 cells per table against the published online supplement |

`checks/RESULTS.md` records the comparison with the paper,
`checks/PYTHON.md` the comparison of R with Python and `checks/RCPP.md` the
comparison of R with Rcpp. The numbers compared are
in `checks/paper_values.csv` (the tables) and `checks/figure_values.csv`
(the values plotted in the figures of the paper). The original figure files
are available on request. Every function in `R/` and
`python/riskdiff/` has unit tests (`tests/testthat/`, `python/tests/`); the R
tests also compare each test statistic and the simulation with the functions
of the original runs, kept in `checks/legacy/`. The tests in `rcpp/tests/`
compare every C++ function with its R function. `archive/README.md` describes
the stored runs.

Results on another machine or with another BLAS library may differ in the
last digits.

## Rcpp version

`rcpp/` is the R code with the part that takes the time written in C++
(Rcpp). `rcpp/src/` holds `simulate_block()` of `R/simulation.R` (the
simulation loop: the draws, the eight tests and the rejection counts) and
`p_values()` of `R/tests.R` (the eight tests, with the pieces of Tnew from
`R/moments.R`). Each C++ function has the name and the arguments of its R
function. `rcpp/R/load.R` compiles them and puts them in place of the R
functions, so everything else runs as before and calls C++: the scripts in
`rcpp/scripts/` run the scripts of `scripts/` this way, with the same options
and output files.

```r
source("R/setup.R")
source("rcpp/R/load.R")     # compiles rcpp/src/ on the first call
simulate_block("size", "exponential", "constant", 10, 200)   # the R block, run in C++
```

What stays in R: the settings (`R/designs.R`), the statistics of each test
(`all_tests()`), the storing and reading of the runs, the parallel processes,
the tables and the plots.

The outputs equal those of R in every byte (`checks/RCPP.md`): the C++ code
draws from R's random number generator in the order of the R code, calls R's
own distribution functions and `round()`, and adds its sums as R does.
All 54 blocks rerun with B = 10000 in C++ equal the stored runs of R in
`archive/`, byte for byte. `rcpp/tests/` holds the unit tests: every C++
function against its R function under fixed seeds, with identical values and
the same state of the random number generator afterwards.

Compiling the C++ files takes about 10 s, once; the compiled files are kept
in the temporary folder of the machine (or in the folder named by
`RISKDIFF_RCPP_CACHE`).

## Why Rcpp

The R code is the reference, but it is slow: the full simulation runs of the
paper (54 blocks, 10000 replications per grid value) take about 13 minutes
on 8 cores. The Rcpp version runs the same seeded work about 50 times faster
in the simulation itself and gives the same output files, byte for byte
(`checks/BENCHMARK.md`; 8 core Apple M2, medians of 5 runs):

| Work | R | Rcpp | Speedup |
|---|---|---|---|
| One block (Table 9, k = 20), B = 1000, 1 core | 15.0 s | 0.30 s | 49.7x |
| All 54 blocks, B = 200, 1 core | 122.7 s | 2.3 s | 53.6x |
| Tables 7 to 15, `--rerun --B=200`, 1 core, whole script | 64.9 s | 2.8 s | 22.8x |
| Full runs (B = 10000), 8 cores | about 13 min (estimated) | 41 s (measured) | |

A whole script also starts R and draws its figure, which takes the same time
in both versions, so the speedup of a whole script is smaller.

## Data

The three meta-analyses are typed from Tables 3 to 5 of the paper
([doi.org/10.1080/02331888.2019.1675162](https://doi.org/10.1080/02331888.2019.1675162)).

- **Anti-infective-treated central venous catheters**, 18 trials
  (`data/niel_weise.csv`): Niël-Weise BS, Stijnen T, Van den Broek PJ.
  Anti-infective-treated central venous catheters: a systematic review of
  randomized controlled trials. *Intensive Care Med.* 2007;33(12):2058-2068.
- **Electronic fetal heart rate monitoring**, 7 cohort studies
  (`data/hornbuckle.csv`): Hornbuckle J, Vail A, Abrams K, et al. Bayesian
  interpretation of trials: the example of intrapartum electronic fetal
  heart rate monitoring. *BJOG.* 2000;107(1):3-10; as cited in Sweeting MJ,
  Sutton AJ, Lambert PC. What to add to nothing? Use and avoidance of
  continuity corrections in meta-analysis of sparse data. *Stat Med.*
  2004;23(9):1351-1375.
- **Percutaneous coronary intervention versus optimal medical therapy**,
  9 trials (`data/pursnani.csv`): Pursnani S, Korley F, Gopaul R, et al.
  Percutaneous coronary intervention versus optimal medical therapy in
  stable coronary artery disease. *Circ Cardiovasc Interv.* 2012;5:476-490.

## Software versions

`nix run .#versions` prints them; `nix flake check` compares them with this
list.

```
nixpkgs  NixOS/nixpkgs f3aa7d3d72c2bc66e0f30f4262d7ec2e33c9eab2

Python   3.14.7
  numpy        2.5.2
  scipy        1.18.1
  pandas       3.0.4
  matplotlib   3.11.1
  numba        0.67.0
  pytest       9.1.1

R        4.6.1
  ggplot2      4.0.3
  testthat     3.3.2
  Rcpp         1.1.2
```

## Citation

Please cite the paper above when you use this code.

## License

The code is under the MIT License (`LICENSE`). The data in `data/` are the
counts printed in the published meta-analyses cited in Data; cite those
papers when you use them.
