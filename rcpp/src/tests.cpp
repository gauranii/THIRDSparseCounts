// -----------------------------------------------------------------------------
// File:    rcpp/src/tests.cpp
// Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
//          with sparse count data. Statistics 53(6):1306-1328.
//          Table 6, Figures 1 to 3, Tables 7 to 15.
// Purpose: p_values() of R/tests.R in C++: the eight p-values rounded to
//          four decimals, with the same name and arguments. The eight tests
//          themselves are in tests_core.h. The functions of R/tests.R that
//          return the statistics (all_tests(), qwls(), ...) stay in R.
// Inputs:  None.
// Outputs: None.
// Usage:   source("R/setup.R"); source("rcpp/R/load.R")
//          p_values(c(1, 0, 2), c(0, 1, 1), c(20, 40, 80), c(20, 40, 80))
// Source:  R/tests.R (p_values), R/moments.R.
// -----------------------------------------------------------------------------
// [[Rcpp::plugins(riskdiff)]]
#include "tests_core.h"

// The studies as numbers; the four vectors must have the same length.
riskdiff::Studies as_studies(Rcpp::NumericVector x1, Rcpp::NumericVector x2,
                             Rcpp::NumericVector n1, Rcpp::NumericVector n2) {
  R_xlen_t k = n1.size();
  if (x1.size() != k || x2.size() != k || n2.size() != k) {
    Rcpp::stop("x1, x2, n1 and n2 must have the same length");
  }
  riskdiff::Studies s;
  s.x1.assign(x1.begin(), x1.end());
  s.x2.assign(x2.begin(), x2.end());
  s.n1.assign(n1.begin(), n1.end());
  s.n2.assign(n2.begin(), n2.end());
  return s;
}

// [[Rcpp::export]]
Rcpp::NumericVector p_values(Rcpp::NumericVector x1, Rcpp::NumericVector x2,
                             Rcpp::NumericVector n1, Rcpp::NumericVector n2) {
  double p[riskdiff::N_TESTS];
  riskdiff::raw_p_values(as_studies(x1, x2, n1, n2), p);
  Rcpp::NumericVector out(riskdiff::N_TESTS);
  for (int t = 0; t < riskdiff::N_TESTS; t++) out[t] = riskdiff::r_round(p[t], 4);
  out.names() = Rcpp::CharacterVector::create("QWLS", "ZWLS", "ZLWLS", "ZWLSR", "ZV", "ZK",
                                              "Qs", "Tnew");
  return out;
}
