# -----------------------------------------------------------------------------
# File:    tests/testthat.R
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328.
# Purpose: Run the unit tests of the functions in R/: every file
#          tests/testthat/test-*.R, on small inputs with known answers and
#          against the functions of the original runs (checks/legacy/).
# Inputs:  tests/testthat/test-*.R; the tests read data/ and checks/legacy/
#          and write only to temporary folders.
# Outputs: prints one line per test file; exit status 1 if a test fails.
# Usage:   Rscript tests/testthat.R      # from anywhere, inside `nix develop`
#          nix run .#test                # this and the Python tests
# -----------------------------------------------------------------------------

library(testthat)

runner <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
tests_dir <- file.path(dirname(normalizePath(runner)), "testthat")

test_dir(tests_dir, reporter = "summary", stop_on_failure = TRUE, stop_on_warning = FALSE)
