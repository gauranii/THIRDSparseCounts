# R and Rcpp run times

Written by `checks/write_benchmark.R` from `bash checks/benchmark.sh <work dir>`
(see Rerun). Times are wall-clock seconds on an 8 core Apple M2 laptop (16 GB), with no other heavy jobs,
the C++ files compiled beforehand. The blocks are timed inside R; the scripts
are timed whole, start of R included. Every run of R and of Rcpp gives the
same output files, byte for byte (last column; the pdf files of the figures
without the two lines of their creation time).

## Same seeded work, 5 runs each

Median (range) over the runs; speedup = median R / median Rcpp.

| Work | Cores | Runs | R (s) | Rcpp (s) | Speedup | Outputs identical |
|---|---|---|---|---|---|---|
| One block (Table 9, k = 20), B = 1000 | 1 | 5 | 15.0 (12.0 to 15.8) | 0.30 (0.18 to 0.30) | 49.7x | 5 of 5 |
| Figure 1, --rerun --B=200 (9 blocks) | 1 | 5 | 23.5 (23.1 to 24.3) | 2.72 (2.68 to 2.85) | 8.6x | 5 of 5 |
| Figure 1, --rerun --B=200 (9 blocks) | 2 | 5 | 18.3 (18.0 to 18.5) | 2.51 (2.41 to 2.54) | 7.3x | 5 of 5 |
| Tables 7 to 15, --rerun --B=200 (27 blocks) | 1 | 5 | 64.9 (64.3 to 66.7) | 2.84 (2.78 to 2.96) | 22.8x | 5 of 5 |
| Tables 7 to 15, --rerun --B=200 (27 blocks) | 2 | 5 | 49.1 (48.0 to 49.3) | 2.50 (2.40 to 2.54) | 19.7x | 5 of 5 |

## The full simulation runs, estimated

All 54 blocks with B = 200 replications per grid value, run once on 1 core,
one block after the other (`checks/benchmark_blocks.R`). The full runs have
B = 10000; the estimate is the 1-core time times 10000 / 200, divided by 8
cores, as if the 8 cores shared the work evenly.

| Runs | R, B = 200, 1 core (s) | Rcpp (s) | Speedup | R, full run, 8 cores | Rcpp, full run, 8 cores |
|---|---|---|---|---|---|
| Figures 1 to 3 (size, 27 blocks) | 61.6 | 1.14 | 54.0x | 6 min | 7 s |
| Tables 7 to 15 (power, 27 blocks) | 61.1 | 1.15 | 53.1x | 6 min | 7 s |
| All 54 blocks | 122.7 | 2.29 | 53.6x | 13 min | 14 s |

Outputs of the two versions identical: yes (54 block files).

Measured: the full Rcpp runs (all 54 blocks, B = 10000, `--cores=8`, the
four scripts one after the other, start of R included) took 41 s in all
(`checks/RCPP.md`, section Full runs); every block file equals the stored run
of R byte for byte.

## Rerun

```sh
nix develop
bash checks/benchmark.sh /tmp/benchmark          # RUNS=5 by default; about 18 min
Rscript checks/write_benchmark.R /tmp/benchmark "<machine>" > checks/BENCHMARK.md
```
