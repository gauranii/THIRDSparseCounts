// -----------------------------------------------------------------------------
// File:    rcpp/src/rbase.h
// Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
//          with sparse count data. Statistics 53(6):1306-1328.
//          Table 6, Figures 1 to 3, Tables 7 to 15.
// Purpose: What base R supplies to the code in R/, in C++ and with R's order
//          of operations: sum() and prod() in long double, x^y, sqrt() and
//          log() that keep a missing value, pmin() and pmax() with R's
//          treatment of missing values, the distribution functions with R's
//          treatment of missing arguments, and round().
// Inputs:  None.
// Outputs: None.
// Usage:   #include "rbase.h"   (first, in every file of rcpp/src/)
//          Compiled by rcpp/R/load.R with -ffp-contract=off, so that a
//          product and a sum are never fused into one rounding: R rounds
//          after each operation.
// Source:  R 4.6.1: src/main/summary.c (rsum, rprod, do_pmin),
//          src/main/arithmetic.c (R_pow, R_POW, Rsqrt, R_log, math1),
//          src/library/stats/src/distn.c (math2_2, math3_2),
//          src/nmath/fround.c.
// -----------------------------------------------------------------------------
#ifndef RISKDIFF_RBASE_H
#define RISKDIFF_RBASE_H

#include <Rcpp.h>

#include <cfloat>
#include <cmath>
#include <vector>

#if defined(__clang__)
#pragma STDC FP_CONTRACT OFF
#endif

namespace riskdiff {

typedef std::vector<double> dvec;

// ----- Sums and products, in long double as rsum() and rprod() -----

// A running sum. value() is what sum() returns: the long double total cast
// to double, then added to 0 (do_summary).
struct Sum {
  long double s;
  Sum() : s(0.0) {}
  void add(double x) { s += x; }
  double value() const {
    double total;
    if (s > DBL_MAX) total = R_PosInf;
    else if (s < -DBL_MAX) total = R_NegInf;
    else total = (double) s;
    double out = 0.0;
    out += total;
    return out;
  }
};

inline double r_sum(const dvec& x) {
  Sum total;
  for (std::size_t i = 0; i < x.size(); i++) total.add(x[i]);
  return total.value();
}

// A running product, as rprod(); value() is what prod() returns.
struct Prod {
  long double s;
  Prod() : s(1.0) {}
  void mul(double x) { s *= x; }
  double value() const {
    double total;
    if (s > DBL_MAX) total = R_PosInf;
    else if (s < -DBL_MAX) total = R_NegInf;
    else total = (double) s;
    double out = 1.0;
    out *= total;
    return out;
  }
};

// ----- Arithmetic of one number -----

// x ^ y (R_POW: squares inline, else R's own R_pow).
inline double r_pow(double x, double y) {
  return y == 2.0 ? x * x : R_pow(x, y);
}

// sqrt(x) (math1 with Rsqrt): a missing value stays as it is.
inline double r_sqrt(double x) {
  if (ISNAN(x)) return x;
  if (x == 0.) return x;
  for (int i = 1; i < 12; i++) {
    if (x == i * i) return i;
  }
  return std::sqrt(x);
}

// log(x) (math1 with R_log): a missing value stays as it is.
inline double r_log(double x) {
  if (ISNAN(x)) return x;
  return x > 0 ? std::log(x) : x == 0 ? R_NegInf : R_NaN;
}

// pmax(a, b) and pmin(a, b) at one element, na.rm = FALSE (do_pmin).
inline double r_pmax(double a, double b) {
  if (ISNAN(b)) return b;
  if (ISNAN(a)) return a;
  return b > a ? b : a;
}

inline double r_pmin(double a, double b) {
  if (ISNAN(b)) return b;
  if (ISNAN(a)) return a;
  return b < a ? b : a;
}

// round(x, digits) (fround).
inline double r_round(double x, double digits) {
  return R::fround(x, digits);
}

// ----- Distribution functions, called as R calls them -----

// A missing argument gives NA, another NaN argument NaN (if_NA_Math2_set,
// if_NA_Math3_set).
inline bool na_args(double a, double b, double& out, double c = 0.0) {
  if (ISNA(a) || ISNA(b) || ISNA(c)) {
    out = NA_REAL;
    return true;
  }
  if (ISNAN(a) || ISNAN(b) || ISNAN(c)) {
    out = R_NaN;
    return true;
  }
  return false;
}

// pchisq(q, df, lower.tail = FALSE).
inline double upper_pchisq(double q, double df) {
  double out;
  if (na_args(q, df, out)) return out;
  return R::pchisq(q, df, 0, 0);
}

// pf(q, df1, df2, lower.tail = FALSE).
inline double upper_pf(double q, double df1, double df2) {
  double out;
  if (na_args(q, df1, out, df2)) return out;
  return R::pf(q, df1, df2, 0, 0);
}

// pnorm(z, lower.tail = FALSE).
inline double upper_pnorm(double z) {
  double out;
  if (na_args(z, 0.0, out)) return out;
  return R::pnorm(z, 0.0, 1.0, 0, 0);
}

}  // namespace riskdiff

#endif
