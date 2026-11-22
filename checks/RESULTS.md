# Comparison with the paper

Written by `bash checks/run_checks.sh`, which builds every table and figure with the
default settings of its script and compares each with the paper by code.

7 checks agree; 15 are not built because `archive/` has no stored runs.

## Tables

Cells compared with the published paper (Tables 3 to 6) and with the power tables of
the manuscript of 2018-05-28 (Tables 7 to 15). `data/*.csv` are the files the study
tables are made from. Table 1 lists settings and Table 2 is a summary in words; they
have no numbers to compare.

| Output | Cells | Equal | Largest difference | Status |
|---|---|---|---|---|
| Table 3 | 36 | 36 | - | OK |
| `data/niel_weise.csv` | 36 | 36 | - | OK |
| Table 4 | 14 | 14 | - | OK |
| `data/hornbuckle.csv` | 14 | 14 | - | OK |
| Table 5 | 18 | 18 | - | OK |
| `data/pursnani.csv` | 18 | 18 | - | OK |
| Table 6 | 24 | 24 | 0.0000 | OK |
| Table 7 | 240 | - | - | not built: no stored runs in archive/ |
| Table 8 | 240 | - | - | not built: no stored runs in archive/ |
| Table 9 | 240 | - | - | not built: no stored runs in archive/ |
| Table 10 | 240 | - | - | not built: no stored runs in archive/ |
| Table 11 | 240 | - | - | not built: no stored runs in archive/ |
| Table 12 | 240 | - | - | not built: no stored runs in archive/ |
| Table 13 | 240 | - | - | not built: no stored runs in archive/ |
| Table 14 | 240 | - | - | not built: no stored runs in archive/ |
| Table 15 | 240 | - | - | not built: no stored runs in archive/ |

Columns of Table 6, compared in the printed order:

| Paper column | Repository column |
|---|---|
| Tnew | Tnew |
| QWLS | QWLS |
| Z2WLS | ZWLS |
| ZLWLS | ZLWLS |
| Z2WLSR | ZV |
| Z2V | ZK |
| Z2K | ZWLSR |
| Qs | Qs |

## Figures

The 720 values each figure plots (8 tests, 10 values of C, 9 panels), compared with
the values read from the figure file of 2018-01-23 and from the file the script
draws. A value read from a pdf file is exact to about 0.00005; two values are equal
when they differ by at most 0.0001.

| Figure | Compared with | Points | Equal | Largest difference | Status |
|---|---|---|---|---|---|
| Figure 1 | figure of 2018-01-23 | 720 | - | - | not built: no stored runs in archive/ |
| Figure 1 | figure drawn by the script | 720 | - | - | not built: no stored runs in archive/ |
| Figure 2 | figure of 2018-01-23 | 720 | - | - | not built: no stored runs in archive/ |
| Figure 2 | figure drawn by the script | 720 | - | - | not built: no stored runs in archive/ |
| Figure 3 | figure of 2018-01-23 | 720 | - | - | not built: no stored runs in archive/ |
| Figure 3 | figure drawn by the script | 720 | - | - | not built: no stored runs in archive/ |

