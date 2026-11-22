# -----------------------------------------------------------------------------
# File:    R/setup.R
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328.
#          All figures and tables.
# Purpose: Loader sourced first by every script: finds the repository root,
#          sources the library files in R/, and defines the settings of the
#          paper, the project paths and the command line parser.
# Inputs:  None.
# Outputs: None.
# Usage:   source("R/setup.R")   # from a script started in the repository root
# Source:  size_fcns.R, power_fcns.R (2018-05-15): settings of the runs.
# -----------------------------------------------------------------------------

#' Path of the file that `source()` is reading.
#'
#' @return The path given to the innermost running `source()` call.
sourced_file <- function() {
  for (frame in rev(sys.frames())) {
    if (!is.null(frame$ofile)) return(frame$ofile)
  }
  stop("R/setup.R must be loaded with source()")
}

REPO_ROOT <- normalizePath(file.path(dirname(sourced_file()), ".."))

for (file in c("moments.R", "tests.R", "designs.R", "simulation.R", "real_data.R", "plots.R")) {
  source(file.path(REPO_ROOT, "R", file))
}

# ----- Settings of the paper, passed to the functions as `settings` -----
PAPER <- list(
  seed        = 8791,   # seed of every simulation block
  alpha       = 0.05,   # significance level
  B           = 10000,  # replications per grid value
  figure_size = 7       # width and height of every figure, inches
)

# ----- Paths -----

#' Folders of the project.
#'
#' @param root Repository root.
#' @param output Folder in which results/ and figures/ are written.
#' @return Named list of paths: `data`, `archive`, `output`, `results`,
#'   `figures`.
project_paths <- function(root, output = Sys.getenv("RISKDIFF_OUTPUT", root)) {
  list(data    = file.path(root, "data"),
       archive = file.path(root, "archive"),
       output  = output,
       results = file.path(output, "results"),
       figures = file.path(output, "figures"))
}

PATHS <- project_paths(REPO_ROOT)

#' Path of an output file, creating its folder when needed.
#'
#' @param folder Output folder (for example `paths$results`).
#' @param name File name.
#' @return The path `folder/name`.
output_file <- function(folder, name) {
  dir.create(folder, showWarnings = FALSE, recursive = TRUE)
  file.path(folder, name)
}

# ----- Command line -----

#' The header comment of a script, without the comment signs.
#'
#' @param file Path of the script.
#' @return Character vector, one element per line of the header.
script_header <- function(file) {
  lines <- readLines(file)
  rules <- grep("^# -{20,}$", lines)
  if (length(rules) < 2) return(character(0))
  sub("^# ?", "", lines[(rules[1] + 1):(rules[2] - 1)])
}

#' Path of the script Rscript is running.
#'
#' @return The path, or NA when R was not started with a script.
running_script <- function() {
  file <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
  if (length(file) == 1) file else NA_character_
}

#' Read `--name=value` arguments and bare `--name` flags.
#'
#' Every script accepts `--help` (print the header of the script and stop).
#'
#' @param defaults Named list of options and their default values. A value
#'   given on the command line is converted to the type of its default; a
#'   flag sets a logical default to TRUE.
#' @param args Command line arguments.
#' @param script Path of the script, for `--help`.
#' @return `defaults` with the values given on the command line.
parse_args <- function(defaults = list(), args = commandArgs(trailingOnly = TRUE),
                       script = running_script()) {
  if ("--help" %in% args) {
    cat(script_header(script), sep = "\n")
    quit(status = 0)
  }
  pairs <- regmatches(args, regexec("^--([A-Za-z_]+)(=(.*))?$", args))
  if (any(lengths(pairs) != 4)) stop("arguments must look like --name=value or --name")
  for (pair in pairs) {
    name <- pair[2]
    if (!name %in% names(defaults)) stop("unknown argument --", name)
    is_flag <- pair[3] == ""
    if (is_flag != is.logical(defaults[[name]])) {
      stop("--", name, if (is_flag) " needs a value" else " takes no value")
    }
    defaults[[name]] <- if (is_flag) TRUE else methods::as(pair[4], class(defaults[[name]]))
  }
  defaults
}

#' Default options of a script that reads or reruns simulations.
#'
#' `--rerun` recomputes the simulation blocks instead of reading the stored
#' runs, `--B` sets the replications per grid value, `--cores` the number of
#' blocks computed at the same time.
#'
#' @param settings Settings of the paper (`B`).
#' @return Named list of defaults for `parse_args()`.
simulation_options <- function(settings = PAPER) {
  list(rerun = FALSE, B = settings$B, cores = 2)
}

#' Print a time-stamped message.
#'
#' @param msg Format of the message, as for `sprintf()`.
#' @param ... Values for the format.
#' @return NULL, invisibly.
log_message <- function(msg, ...) {
  cat(format(Sys.time(), "%Y-%m-%d %H:%M:%S"), "-", sprintf(msg, ...), "\n")
}

# ----- Tables -----

#' The cells of a table as text.
#'
#' A whole number is written without decimals, another number with up to 15
#' significant digits, a missing value as NA.
#'
#' @param table Data frame.
#' @return Character matrix; the first row is the header.
table_cells <- function(table) {
  cell <- function(column) {
    if (is.numeric(column)) {
      text <- sprintf("%.15g", column)
      text[is.na(column)] <- "NA"
      text
    } else {
      ifelse(is.na(column), "NA", as.character(column))
    }
  }
  cells <- vapply(table, cell, character(nrow(table)))
  rbind(names(table), matrix(cells, nrow = nrow(table)), deparse.level = 0)
}

#' Write a table as a csv file.
#'
#' A cell with a comma or a quotation mark is put in quotation marks.
#'
#' @param table Data frame.
#' @param file Path.
#' @return NULL, invisibly.
write_csv <- function(table, file) {
  cells <- table_cells(table)
  quoted <- grepl("[,\"]", cells)
  cells[quoted] <- paste0("\"", gsub("\"", "\"\"", cells[quoted]), "\"")
  writeLines(apply(cells, 1, paste, collapse = ","), file)
  invisible(NULL)
}

#' Print a table: the first column left-aligned, the others right-aligned.
#'
#' @param table Data frame.
#' @return NULL, invisibly.
print_table <- function(table) {
  cells <- table_cells(table)
  for (j in seq_len(ncol(cells))) {
    cells[, j] <- formatC(cells[, j], width = max(nchar(cells[, j])),
                          flag = if (j == 1) "-" else "")
  }
  cat(sub(" +$", "", apply(cells, 1, paste, collapse = "  ")), sep = "\n")
  invisible(NULL)
}
