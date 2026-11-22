# -----------------------------------------------------------------------------
# File:    tests/testthat/test-setup.R
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328.
# Purpose: Unit tests of R/setup.R: paths, the command line parser and the
#          table writers.
# Usage:   Rscript tests/testthat.R
# -----------------------------------------------------------------------------

test_that("sourced_file and running_script find the files being run", {
  file <- tempfile(fileext = ".R")
  writeLines("found <- sourced_file()", file)
  env <- new.env()
  env$sourced_file <- sourced_file
  source(file, local = env)
  expect_equal(normalizePath(env$found), normalizePath(file))
  expect_error(sourced_file(), "must be loaded with source")
  expect_type(running_script(), "character")
})

test_that("the settings of the paper are those of the original runs", {
  expect_equal(PAPER$seed, 8791)
  expect_equal(PAPER$alpha, 0.05)
  expect_equal(PAPER$B, 10000)
})

test_that("project_paths puts outputs under the output folder", {
  paths <- project_paths("/repo", "/out")
  expect_equal(paths$data, "/repo/data")
  expect_equal(paths$archive, "/repo/archive")
  expect_equal(paths$results, "/out/results")
  expect_equal(paths$figures, "/out/figures")
  expect_true(dir.exists(PATHS$data))
})

test_that("output_file creates the folder", {
  folder <- file.path(tempfile(), "results")
  expect_equal(output_file(folder, "a.csv"), file.path(folder, "a.csv"))
  expect_true(dir.exists(folder))
})

test_that("script_header returns the header of a script", {
  header <- script_header(file.path(REPO_ROOT, "scripts", "table6_pvalues.R"))
  expect_match(header[1], "^File: +scripts/table6_pvalues.R$")
  expect_true(any(grepl("^Usage:", header)))
  file <- tempfile()
  writeLines("x <- 1", file)
  expect_length(script_header(file), 0)
})

test_that("parse_args reads values and flags", {
  defaults <- simulation_options()
  expect_equal(defaults, list(rerun = FALSE, B = 10000, cores = 2))
  opts <- parse_args(defaults, c("--rerun", "--B=200", "--cores=1"))
  expect_true(opts$rerun)
  expect_equal(opts$B, 200)
  expect_equal(opts$cores, 1)
  expect_equal(parse_args(defaults, character(0)), defaults)
  expect_error(parse_args(defaults, "--other=1"), "unknown argument")
  expect_error(parse_args(defaults, "--B"), "needs a value")
  expect_error(parse_args(defaults, "--rerun=1"), "takes no value")
  expect_error(parse_args(defaults, "B=3"), "must look like")
  expect_error(parse_args(list(), "--rerun"), "unknown argument")
})

test_that("table_cells writes whole numbers, decimals and missing values", {
  table <- data.frame(a = c("x", NA), b = c(10, 0.0556), c = c(NA, 3L), check.names = FALSE)
  expect_equal(table_cells(table), rbind(c("a", "b", "c"), c("x", "10", "NA"),
                                         c("NA", "0.0556", "3")))
  expect_equal(dim(table_cells(data.frame(a = 1, b = "z"))), c(2, 2))
})

test_that("write_csv quotes cells with commas", {
  file <- tempfile()
  write_csv(data.frame(n1 = c("a, b", 'say "x"'), k = c(1, 2.5)), file)
  expect_equal(readLines(file), c("n1,k", '"a, b",1', '"say ""x""",2.5'))
  back <- read.csv(file)
  expect_equal(back$n1, c("a, b", 'say "x"'))
})

test_that("print_table aligns the columns", {
  out <- capture.output(print_table(data.frame(Study = c("a", "long name"), p = c("0.1", "0.25"))))
  expect_equal(out, c("Study         p", "a           0.1", "long name  0.25"))
})

test_that("log_message prints the formatted message", {
  expect_output(log_message("wrote %s", "file.csv"), "- wrote file.csv")
})
