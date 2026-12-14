// -----------------------------------------------------------------------------
// File:    rcpp/src/simulation.cpp
// Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
//          with sparse count data. Statistics 53(6):1306-1328.
//          Figures 1 to 3, Tables 7 to 15.
// Purpose: simulate_block() of R/simulation.R in C++: the rejection counts
//          of the eight tests for one block, with the same name and
//          arguments, the same seed set at the start and the same random
//          numbers drawn in the same order (runif for a uniform pi setting,
//          then rbinom for arm 1 and arm 2 of the k studies). The settings
//          of the block (pi setting, grid, n1, risk differences) come from
//          the R functions of R/designs.R, which draw no random numbers. The
//          rest of R/simulation.R (storing and reading the runs, running
//          blocks in parallel) stays in R and calls this function.
// Inputs:  None.
// Outputs: None.
// Usage:   source("R/setup.R"); source("rcpp/R/load.R")
//          simulate_block("size", "exponential", "constant", 10, 200)
// Source:  R/simulation.R (simulate_block), R/designs.R (draw_pi).
// -----------------------------------------------------------------------------
// [[Rcpp::plugins(riskdiff)]]
#include "tests_core.h"

// The R function or object of that name, from the global environment, where
// R/setup.R loads them.
SEXP from_r(const char* name) {
  Rcpp::Environment global = Rcpp::Environment::global_env();
  return global.get(name);
}

// [[Rcpp::export]]
SEXP simulate_block(std::string kind, std::string design, std::string pi, double k,
                    SEXP B, SEXP seed, double alpha) {
  // The settings, as the R function finds them; none draws a random number.
  Rcpp::Function get_element("getElement", R_BaseEnv);
  SEXP setting = get_element(get_element(from_r("PI_SETTINGS"), kind), pi);
  Rcpp::Function grid_values(from_r("grid_values"));
  Rcpp::Function n1_design(from_r("n1_design"));
  Rcpp::Function xi_grid(from_r("xi_grid"));
  Rcpp::Function grid_name(from_r("grid_name"));
  Rcpp::NumericVector grid = grid_values(kind);
  std::size_t G = grid.size();
  std::size_t K = (std::size_t) k;
  double replications = Rf_asReal(B);

  Rcpp::NumericMatrix counts(G, riskdiff::N_TESTS);
  Rcpp::NumericVector discarded(G);

  Rcpp::Function set_seed("set.seed", R_BaseEnv);
  set_seed(seed);
  // draw_pi(): a constant setting has a value, a uniform one its bounds.
  if (Rf_isNull(setting)) Rcpp::stop("invalid arguments");
  Rcpp::List pi_setting(setting);
  bool constant = pi_setting.containsElementNamed("value") && !Rf_isNull(pi_setting["value"]);
  double value = constant ? Rcpp::as<double>(pi_setting["value"]) : 0;
  double lower = constant ? 0 : Rcpp::as<double>(pi_setting["lower"]);
  double upper = constant ? 0 : Rcpp::as<double>(pi_setting["upper"]);

  riskdiff::Studies s;
  s.n2.resize(K);
  s.x1.resize(K);
  s.x2.resize(K);
  riskdiff::dvec prob1(K), prob2(K);
  double p[riskdiff::N_TESTS];
  for (std::size_t i = 0; i < G; i++) {
    for (std::size_t j = 0; j < K; j++) prob1[j] = constant ? value : R::runif(lower, upper);
    Rcpp::NumericVector n1 = n1_design(design, k);
    if ((std::size_t) n1.size() != K) Rcpp::stop("n1_design() must return k sizes");
    s.n1.assign(n1.begin(), n1.end());
    Rcpp::NumericVector xi(K);
    if (kind != "size") xi = xi_grid(grid[i], k);
    for (std::size_t j = 0; j < K; j++) {
      if (kind == "size") {
        prob2[j] = prob1[j] + 0;
        s.n2[j] = grid[i] * s.n1[j];
      } else {
        prob2[j] = prob1[j] + xi[j];
        s.n2[j] = s.n1[j];
      }
    }

    double b = 0;
    while (b < replications) {
      for (std::size_t j = 0; j < K; j++) s.x1[j] = R::rbinom(s.n1[j], prob1[j]);
      for (std::size_t j = 0; j < K; j++) s.x2[j] = R::rbinom(s.n2[j], prob2[j]);
      riskdiff::raw_p_values(s, p);
      bool missing = false;
      for (int t = 0; t < riskdiff::N_TESTS; t++) missing = missing || ISNAN(p[t]);
      if (missing) {
        discarded[i] = discarded[i] + 1;
      } else {
        for (int t = 0; t < riskdiff::N_TESTS; t++) {
          counts(i, t) = counts(i, t) + (riskdiff::r_round(p[t], 4) <= alpha);
        }
        b = b + 1;
      }
    }
  }

  // The data frame of the R function, made by R's data.frame().
  Rcpp::CharacterVector tests = from_r("TEST_NAMES");
  counts.attr("dimnames") = Rcpp::List::create(R_NilValue, tests);
  Rcpp::NumericVector rounded(G);
  for (std::size_t i = 0; i < G; i++) rounded[i] = riskdiff::r_round(grid[i], 4);
  Rcpp::Function data_frame("data.frame", R_BaseEnv);
  Rcpp::List out = data_frame(Rcpp::Named("grid") = rounded, counts, Rcpp::Named("B") = B,
                              Rcpp::Named("discarded") = discarded);
  Rcpp::CharacterVector names = out.names();
  names[0] = Rcpp::as<std::string>(grid_name(kind));
  out.names() = names;
  return out;
}
