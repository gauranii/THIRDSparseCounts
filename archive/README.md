# Stored simulation runs

One csv file per simulation block (one design of n1, one setting of pi1, one
number of studies k):

- `size/<design>_<pi>_k<k>.csv`: the runs behind Figures 1 to 3 (27 blocks),
- `power/<design>_<pi>_k<k>.csv`: the runs behind Tables 7 to 15 (27 blocks).

Each file has ten rows, one per grid value (`C` with n2 = C n1 for size, `u`,
the largest risk difference, for power), and the columns

| Column | Content |
|---|---|
| `C` or `u` | grid value (`u` rounded to four decimals) |
| `QWLS`, `ZWLS`, `ZLWLS`, `ZWLSR`, `ZV`, `ZK`, `Qs`, `Tnew` | number of rejections at level 0.05 |
| `B` | number of replications (10000) |
| `discarded` | draws left out and drawn again because a test had no p-value |

The files were written by

```sh
nix run .#fig1 -- --rerun
nix run .#fig2 -- --rerun
nix run .#fig3 -- --rerun
nix run .#tables7-15 -- --rerun
```

from the repository root, with seed 8791 at the start of every block and
R 4.6.1. The same commands with `py-` in front (`nix run .#py-fig1 -- --rerun`)
write the same files with the Python code.
