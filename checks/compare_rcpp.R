# -----------------------------------------------------------------------------
# File:    checks/compare_rcpp.R
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328.
# Purpose: Compare the files the R scripts and the Rcpp scripts wrote
#          (checks/check_rcpp.sh), byte for byte, and list every cell that
#          differs. csv files are compared whole. pdf files are compared whole
#          except the two lines with the time the file was made
#          (/CreationDate and /ModDate), which differ between any two runs.
#          The printed output of the scripts is compared too, without the
#          time-stamped lines of the reruns. In mode full, the blocks the
#          Rcpp scripts computed with B = 10000 are compared with the stored
#          runs of R in archive/.
# Inputs:  <work dir>/<mode>/{r,rcpp}/<script>/ and <script>.log, .done.
# Outputs: a csv file, one row per script: mode, output, files, values
#          (cells in the csv files), not_identical (files), verdict,
#          r_seconds, rcpp_seconds, cores, problems.
# Usage:   Rscript checks/compare_rcpp.R <mode> <work dir>/<mode> <out.csv> <B>
#          <script> [<script> ...]
#          Run from the repository root. Exit status 1 if a file differs or
#          is missing on one side.
# Source:  checks/check_python.py (the comparison of R with Python).
# -----------------------------------------------------------------------------

args <- commandArgs(trailingOnly = TRUE)
mode <- args[1]
root <- args[2]
out_file <- args[3]
B <- args[4]
scripts <- args[-(1:4)]

#' Files under a folder, relative to it.
files_under <- function(dir) {
  if (!dir.exists(dir)) return(character(0))
  sort(list.files(dir, recursive = TRUE))
}

# Lines of a pdf file that hold the time the file was made.
DATE_LINES <- lapply(c("/CreationDate (D:", "/ModDate (D:"), charToRaw)

#' Bytes of a file; for a pdf file without the lines of its creation time.
content <- function(path) {
  bytes <- readBin(path, "raw", file.info(path)$size)
  if (!grepl("\\.pdf$", path)) return(bytes)
  ends <- c(which(bytes == as.raw(10)), length(bytes))
  starts <- c(1, head(ends, -1) + 1)
  drop <- integer(0)
  for (prefix in DATE_LINES) {
    n <- length(prefix)
    for (i in which(starts + n - 1 <= length(bytes) & bytes[starts] == prefix[1])) {
      if (identical(bytes[starts[i]:(starts[i] + n - 1)], prefix)) {
        drop <- c(drop, starts[i]:ends[i])
      }
    }
  }
  if (length(drop) == 0) bytes else bytes[-drop]
}

#' Number of cells of a csv file.
cells <- function(path) sum(lengths(strsplit(readLines(path), ",", fixed = TRUE)))

#' The cells of two csv files that differ, as text (at most `max` of them).
cell_differences <- function(a, b, max = 5) {
  la <- readLines(a); lb <- readLines(b)
  if (length(la) != length(lb)) return(sprintf("%d rows in R, %d in Rcpp", length(la), length(lb)))
  out <- character(0)
  for (i in seq_along(la)) {
    ca <- strsplit(la[i], ",", fixed = TRUE)[[1]]; cb <- strsplit(lb[i], ",", fixed = TRUE)[[1]]
    n <- max(length(ca), length(cb))
    for (j in seq_len(n)) {
      if (!identical(ca[j], cb[j])) {
        out <- c(out, sprintf("row %d, column %d: R %s, Rcpp %s", i, j, ca[j], cb[j]))
      }
    }
  }
  if (length(out) > max) out <- c(out[1:max], sprintf("and %d more", length(out) - max))
  out
}

#' The printed output of a script without the time-stamped lines.
printed <- function(path) {
  lines <- readLines(path)
  lines[!grepl(" - wrote ", lines, fixed = TRUE)]
}

#' Seconds and cores of a timed run (`<script>.done`), NA if not run.
timing <- function(dir) {
  done <- paste0(dir, ".done")
  if (!file.exists(done)) return(c(NA, NA))
  as.numeric(strsplit(readLines(done), ",")[[1]])
}

#' Compare pairs of files: names, the two folders; returns the problems.
compare_files <- function(names, dir_a, dir_b) {
  problems <- character(0)
  for (name in names) {
    a <- file.path(dir_a, name); b <- file.path(dir_b, name)
    if (!file.exists(b)) { problems <- c(problems, paste(name, "missing in Rcpp")); next }
    if (!identical(content(a), content(b))) {
      detail <- if (grepl("\\.csv$", name)) paste(cell_differences(a, b), collapse = "; ") else ""
      problems <- c(problems, paste0(name, " differs", if (nzchar(detail)) ": ", detail))
    }
  }
  problems
}

rows <- list()
for (script in scripts) {
  r_dir <- file.path(root, "r", script)
  cpp_dir <- file.path(root, "rcpp", script)
  if (mode == "full") {
    # The blocks Rcpp computed, against the stored runs of R.
    names <- grep("^archive/", files_under(cpp_dir), value = TRUE)
    problems <- compare_files(names, cpp_dir, ".")
    problems <- sub(" missing in Rcpp$", " missing in archive/", problems)
    reference <- names
    ref_dir <- "."
  } else {
    reference <- files_under(r_dir)
    problems <- compare_files(reference, r_dir, cpp_dir)
    extra <- setdiff(files_under(cpp_dir), reference)
    if (length(extra) > 0) problems <- c(problems, paste(extra, "missing in R"))
    if (!identical(printed(paste0(r_dir, ".log")), printed(paste0(cpp_dir, ".log")))) {
      problems <- c(problems, "printed output differs")
    }
    ref_dir <- r_dir
  }
  csv <- grep("\\.csv$", reference, value = TRUE)
  r_time <- timing(r_dir); cpp_time <- timing(cpp_dir)
  rows[[length(rows) + 1]] <- data.frame(
    mode = mode, output = script, B = if (mode == "archive") NA else B,
    files = length(reference),
    values = sum(vapply(file.path(ref_dir, csv), cells, 0)),
    not_identical = length(problems),
    verdict = if (length(reference) > 0 && length(problems) == 0) "identical" else "DIFFERENT",
    r_seconds = r_time[1], rcpp_seconds = cpp_time[1], cores = cpp_time[2],
    problems = paste(problems, collapse = " | "))
}
table <- do.call(rbind, rows)
write.csv(table, out_file, row.names = FALSE, na = "")
print(table[, c("output", "files", "values", "not_identical", "verdict")], row.names = FALSE)
if (any(table$verdict != "identical")) quit(status = 1)
