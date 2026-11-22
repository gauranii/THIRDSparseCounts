# -----------------------------------------------------------------------------
# File:    tests/testthat/test-real_data.R
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328.
# Purpose: Unit tests of R/real_data.R: the three data sets against the
#          vectors of the original script, their layout, and Table 6.
# Usage:   Rscript tests/testthat.R
# -----------------------------------------------------------------------------

pairs_of <- function(x, n) sort(paste(x, n, sep = "/"))

test_that("read_study_data reads the three data sets", {
  expect_equal(nrow(read_study_data("niel_weise", PATHS)), 18)
  expect_equal(nrow(read_study_data("hornbuckle", PATHS)), 7)
  data <- read_study_data("pursnani", PATHS)
  expect_equal(nrow(data), 9)
  expect_named(data, c("study", "events_treatment", "n_treatment", "events_control", "n_control"))
  expect_type(data$n_treatment, "double")
  expect_error(read_study_data("other", PATHS), "unknown data set")
})

test_that("the data sets hold the studies of the original script", {
  rows <- function(a, na, b, nb) sort(paste(a, na, b, nb))
  d <- read_study_data("pursnani", PATHS)
  old <- LEGACY_DATA$pursnani
  expect_equal(d$events_treatment, old$X1)
  expect_equal(d$n_treatment, old$n1)
  expect_equal(d$events_control, old$X2)
  expect_equal(d$n_control, old$n2)
  d <- read_study_data("hornbuckle", PATHS)   # the same studies in another order
  old <- LEGACY_DATA$hornbuckle
  expect_equal(rows(d$events_treatment, d$n_treatment, d$events_control, d$n_control),
               rows(old$X1, old$n1, old$X2, old$n2))
  d <- read_study_data("niel_weise", PATHS)   # another order, the control arm first
  old <- LEGACY_DATA$niel_weise
  expect_equal(rows(d$events_treatment, d$n_treatment, d$events_control, d$n_control),
               rows(old$X2, old$n2, old$X1, old$n1))
})

test_that("study_table prints events over totals under the arm names of the paper", {
  table <- study_table("hornbuckle", read_study_data("hornbuckle", PATHS))
  expect_named(table, c("Study", "EFM given", "EFM not given"))
  expect_equal(table[["EFM given"]][6], "10/45880")
  expect_equal(table[["EFM not given"]][6], "45/66208")
  table <- study_table("pursnani", read_study_data("pursnani", PATHS))
  expect_equal(table$Study[9], "COURAGE (5 years) 2007")
  expect_equal(table$PCI[9], "85/1149")
})

test_that("study_pvalues equals the original functions on the original vectors", {
  for (name in names(STUDY_DATA)) {
    old <- LEGACY_DATA[[name]]
    legacy <- legacy_p_values(old$X1, old$X2, old$n1, old$n2)[2, LEGACY_NAMES]
    expect_equal(unname(study_pvalues(read_study_data(name, PATHS))), unname(legacy), info = name)
  }
})

test_that("table6_pvalues gives the p-values of the paper", {
  table <- table6_pvalues(PATHS)
  expect_named(table, c("Study data", TABLE6_TESTS))
  expect_equal(table[["Study data"]], c("Niel-Weise et al.", "Hornbuckle et al.", "Pursnani et al."))
  published <- rbind(
    c("0.0000", "0.0006", "0.0004", "0.0023", "0.3683", "0.1920", "0.1804", "0.0666"),
    c("0.0034", "0.0015", "0.0043", "0.0063", "1.0000", "0.2055", "0.1695", "0.6089"),
    c("0.0334", "0.0593", "0.1186", "0.0660", "1.0000", "0.7072", "0.4046", "0.0831"))
  expect_equal(unname(as.matrix(table[TABLE6_TESTS])), published)
})
