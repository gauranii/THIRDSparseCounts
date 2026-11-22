# Comparison of R with Python

Written by `bash checks/check_python.sh`, which builds the outputs with the R scripts
and with the Python scripts and compares the files the two write, byte for byte.
The Python code draws the same random numbers as R (set.seed, runif, rbinom), so a
rerun gives the same rejection counts in both.

| Outputs | csv files equal | Cells in them | Printed outputs equal | Status |
|---|---|---|---|---|
| Tables 1 and 3 to 6 | 5 of 5 | 234 | 5 of 5 | OK |
| All simulation blocks recomputed with B = 100 (seed 8791): rejection counts of every block, values of Figures 1 to 3, Tables 7 to 15 | 66 of 66 | 21579 | 4 of 4 | OK |
| Figures 1 to 3 and Tables 7 to 15 from the stored runs | - | - | - | not built: no stored runs in archive/ |
