# -----------------------------------------------------------------------------
# File:    R/real_data.R
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328.
#          Tables 3 to 6.
# Purpose: The three meta-analyses of the paper: read the study data, lay
#          them out as Tables 3 to 5, and compute the p-values of the eight
#          tests on each (Table 6).
# Inputs:  data/niel_weise.csv, data/hornbuckle.csv, data/pursnani.csv.
# Outputs: None.
# Usage:   source("R/setup.R"); table6_pvalues(PATHS)
# Source:  RealData_final.R (2018-02-12).
# -----------------------------------------------------------------------------

# The data sets in the order of Tables 3, 4, 5, with the arm names the paper
# prints and the row labels of Table 6.
STUDY_DATA <- list(
  niel_weise = list(table = 3, label = "Niel-Weise et al.", arms = c("Treatment", "Control")),
  hornbuckle = list(table = 4, label = "Hornbuckle et al.",
                    arms = c("EFM given", "EFM not given")),
  pursnani = list(table = 5, label = "Pursnani et al.", arms = c("PCI", "OMT")))

# Order of the columns of Table 6.
TABLE6_TESTS <- c("Tnew", "QWLS", "ZWLS", "ZLWLS", "ZV", "ZK", "ZWLSR", "Qs")

#' Read one of the data sets.
#'
#' @param name "niel_weise", "hornbuckle" or "pursnani".
#' @param paths Project paths.
#' @return Data frame: `study`, `events_treatment`, `n_treatment`,
#'   `events_control`, `n_control`.
read_study_data <- function(name, paths) {
  if (!name %in% names(STUDY_DATA)) stop("unknown data set: ", name)
  data <- read.csv(file.path(paths$data, paste0(name, ".csv")), check.names = FALSE)
  expected <- c("study", "events_treatment", "n_treatment", "events_control", "n_control")
  if (!identical(names(data), expected)) stop("unexpected columns in ", name, ".csv")
  data[expected[-1]] <- lapply(data[expected[-1]], as.numeric)  # products exceed integers
  data
}

#' A data set laid out as in the paper: events/total per arm.
#'
#' @param name Name of the data set.
#' @param data Data frame of `read_study_data()`.
#' @return Data frame: `Study` and one column per arm, named as in the paper.
study_table <- function(name, data) {
  arms <- STUDY_DATA[[name]]$arms
  out <- data.frame(Study = data$study,
                    first = sprintf("%d/%d", data$events_treatment, data$n_treatment),
                    second = sprintf("%d/%d", data$events_control, data$n_control))
  names(out)[2:3] <- arms
  out
}

#' P-values of the eight tests on one data set.
#'
#' @param data Data frame of `read_study_data()`.
#' @return Named numeric vector (`TEST_NAMES`), rounded to four decimals.
study_pvalues <- function(data) {
  p_values(data$events_treatment, data$events_control, data$n_treatment, data$n_control)
}

#' Table 6: p-values of the eight tests on the three data sets.
#'
#' @param paths Project paths.
#' @return Data frame with one row per data set: `Study data` and the
#'   p-values with four decimals (text), in the order of `TABLE6_TESTS`.
table6_pvalues <- function(paths) {
  rows <- lapply(names(STUDY_DATA), function(name) {
    p <- study_pvalues(read_study_data(name, paths))
    data.frame(label = STUDY_DATA[[name]]$label, t(sprintf("%.4f", p[TABLE6_TESTS])))
  })
  out <- do.call(rbind, rows)
  names(out) <- c("Study data", TABLE6_TESTS)
  out
}
