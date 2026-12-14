// -----------------------------------------------------------------------------
// File:    rcpp/src/tests_core.h
// Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
//          with sparse count data. Statistics 53(6):1306-1328.
//          Table 6, Figures 1 to 3, Tables 7 to 15.
// Purpose: The eight tests of R/tests.R and the pieces of Tnew in
//          R/moments.R, in C++, with R's order of operations: one function
//          per R function, and raw_p_values(), the eight p-values before
//          rounding. Shared by tests.cpp and simulation.cpp.
// Inputs:  None.
// Outputs: None.
// Usage:   #include "tests_core.h"
// Source:  R/tests.R, R/moments.R.
// -----------------------------------------------------------------------------
#ifndef RISKDIFF_TESTS_CORE_H
#define RISKDIFF_TESTS_CORE_H

#include "rbase.h"

namespace riskdiff {

const int N_TESTS = 8;  // QWLS, ZWLS, ZLWLS, ZWLSR, ZV, ZK, Qs, Tnew
const double SQUARE_FLOOR = 10e-16;

// The data of the k studies: events and sample sizes of the two arms.
struct Studies {
  dvec x1, x2, n1, n2;
  std::size_t k() const { return n1.size(); }
};

// ----- risk_differences() -----

struct RiskDiff {
  dvec theta1, theta2, y, w;
};

inline RiskDiff risk_differences(const Studies& s) {
  std::size_t k = s.k();
  RiskDiff d;
  d.theta1.resize(k); d.theta2.resize(k); d.y.resize(k); d.w.resize(k);
  for (std::size_t i = 0; i < k; i++) {
    double p1 = s.x1[i] / s.n1[i];
    double p2 = s.x2[i] / s.n2[i];
    d.theta1[i] = p1 * (1 - p1);
    d.theta2[i] = p2 * (1 - p2);
    d.y[i] = p1 - p2;
    d.w[i] = d.theta1[i] / (s.n1[i] - 1) + d.theta2[i] / (s.n2[i] - 1);
  }
  return d;
}

// which(v != 0): a missing value is left out.
inline std::vector<std::size_t> nonzero(const dvec& v) {
  std::vector<std::size_t> keep;
  for (std::size_t i = 0; i < v.size(); i++) {
    if (!ISNAN(v[i]) && v[i] != 0) keep.push_back(i);
  }
  return keep;
}

// sum(y / w) / sum(1 / w) over the kept studies.
inline double weighted_mean(const dvec& y, const dvec& w, const std::vector<std::size_t>& keep) {
  Sum a, b;
  for (std::size_t j = 0; j < keep.size(); j++) {
    a.add(y[keep[j]] / w[keep[j]]);
    b.add(1 / w[keep[j]]);
  }
  return a.value() / b.value();
}

// floored_square(): z^2, 10e-16 if z < 0, NA if z is missing.
inline double floored_square(double z) {
  if (ISNAN(z)) return NA_REAL;
  return z < 0 ? SQUARE_FLOOR : z * z;
}

// ----- qwls(), zwls(), zlwls(), zwlsr() -----

struct Q {
  double statistic, df, p_value;
  dvec terms;
};

inline Q qwls(const Studies& s) {
  RiskDiff d = risk_differences(s);
  std::vector<std::size_t> keep = nonzero(d.w);
  double tau = weighted_mean(d.y, d.w, keep);
  Q q;
  Sum total;
  for (std::size_t j = 0; j < keep.size(); j++) {
    double term = r_pow(d.y[keep[j]] - tau, 2) / d.w[keep[j]];
    q.terms.push_back(term);
    total.add(term);
  }
  q.statistic = total.value();
  q.df = (double) keep.size() - 1;
  q.p_value = q.df > 0 ? upper_pchisq(q.statistic, q.df) : NA_REAL;
  return q;
}

inline double zwls_p(const Q& q) {
  double z = (q.statistic - q.df) / r_sqrt(2 * q.df);
  double zsq = floored_square(z);
  if (ISNAN(zsq)) return NA_REAL;
  return q.df > 0 ? upper_pf(zsq, 1, q.df) : NA_REAL;
}

inline double zlwls_p(const Q& q) {
  double z = (0.5 * r_log(q.statistic / q.df) + 1 / (2 * q.df)) / r_sqrt(1 / (2 * q.df));
  return upper_pnorm(z);
}

inline double zwlsr_p(const Q& q) {
  Sum r;
  for (std::size_t j = 0; j < q.terms.size(); j++) r.add((q.terms[j] - 1) * (q.terms[j] - 1));
  double ts = (q.statistic - q.df) * (q.statistic - q.df) / r.value();
  return q.df > 0 ? upper_pf(ts, 1, q.df) : NA_REAL;
}

// ----- zv(), zk() -----

inline double zv_p(const Studies& s) {
  RiskDiff d = risk_differences(s);
  std::size_t k = s.k();
  dvec a(k);
  for (std::size_t i = 0; i < k; i++) {
    double n1 = s.n1[i], n2 = s.n2[i], t1 = d.theta1[i], t2 = d.theta2[i];
    double var1 = (t1 * (1 + 3 * t1 * (n1 - 2))) / r_pow(n1, 3);
    double var2 = (t2 * (1 + 3 * t2 * (n2 - 2))) / r_pow(n2, 3);
    double var3 = (6 * t1 * t2) / (n1 * n2);
    double var4 = r_pow((t1 / n1) + (t2 / n2), 2);
    a[i] = var1 + var2 + var3 - var4;
  }
  std::vector<std::size_t> keep = nonzero(d.w);
  double tau = weighted_mean(d.y, d.w, keep);
  Sum zs, zsqs;
  for (std::size_t j = 0; j < keep.size(); j++) {
    std::size_t i = keep[j];
    double e = r_pow(d.y[i] - tau, 2) - d.w[i];
    zs.add(e / a[i]);
    zsqs.add(r_pow(e, 2) / (a[i] * a[i]));
  }
  double z = zs.value() / r_sqrt(zsqs.value());
  double df = (double) keep.size() - 1;
  double zsq = floored_square(z);
  if (ISNAN(zsq)) return NA_REAL;
  return df > 0 ? upper_pf(zsq, 1, df) : NA_REAL;
}

inline double zk_p(const Studies& s) {
  RiskDiff d = risk_differences(s);
  std::size_t k = s.k();
  dvec a(k), b(k);
  Sum yb, ib;
  for (std::size_t i = 0; i < k; i++) {
    a[i] = (1 / s.n1[i] + 1 / s.n2[i]) * (1 / s.n1[i] + 1 / s.n2[i]);
    b[i] = 1 / s.n1[i] + 1 / s.n2[i];
    yb.add(d.y[i] / b[i]);
    ib.add(1 / b[i]);
  }
  double tau = yb.value() / ib.value();
  Sum qs, rs;
  for (std::size_t i = 0; i < k; i++) {
    double e = r_pow(d.y[i] - tau, 2) - d.w[i];
    qs.add(e / a[i]);
    rs.add(r_pow(e, 2) / (a[i] * a[i]));
  }
  double z = qs.value() / r_sqrt(rs.value());
  double ts = z * z;
  double df = (double) k - 1;
  return df > 0 ? upper_pf(ts, 1, df) : NA_REAL;
}

// ----- wilson_limits(), qs() -----

inline void wilson_limits(double x, double n, double& lower, double& upper) {
  double p = x / n;
  double zsq = r_pow(R::qnorm(0.975, 0.0, 1.0, 1, 0), 2);
  double c1 = 1 + zsq / n;
  double c2 = 2 * p + zsq / n;
  double c3 = r_pow(p, 2);
  double root = r_sqrt(r_pow(c2, 2) - 4 * c1 * c3);
  double lo = (c2 - root) / (2 * c1);
  double up = (c2 + root) / (2 * c1);
  double nonzero_x = ISNAN(x) ? NA_REAL : (double) (x != 0);
  lower = r_pmax(lo, 0) * nonzero_x;
  upper = r_pmin(up, 1);
}

inline double qs_p(const Studies& s) {
  std::size_t k = s.k();
  dvec a(k), y(k);
  for (std::size_t i = 0; i < k; i++) {
    double lo1, up1, lo2, up2;
    wilson_limits(s.x1[i], s.n1[i], lo1, up1);
    wilson_limits(s.x2[i], s.n2[i], lo2, up2);
    double delta = lo1 * (1 - lo1) / s.n1[i] + up2 * (1 - up2) / s.n2[i];
    double epsilon = lo2 * (1 - lo2) / s.n2[i] + up1 * (1 - up1) / s.n1[i];
    a[i] = r_pmax(delta, epsilon);
    y[i] = s.x1[i] / s.n1[i] - s.x2[i] / s.n2[i];
  }
  std::vector<std::size_t> keep = nonzero(a);
  double tau = weighted_mean(y, a, keep);
  Sum q;
  for (std::size_t j = 0; j < keep.size(); j++) {
    q.add(r_pow(y[keep[j]] - tau, 2) / a[keep[j]]);
  }
  double df = (double) keep.size() - 1;
  return df > 0 ? upper_pchisq(q.value(), df) : NA_REAL;
}

// ----- pi_mom(), theta_lc(), var_d() of R/moments.R, and tnew() -----

// Unbiased estimate of pi^l (l = 1, ..., 4) of one study.
inline double pi_mom(double pi_hat, double n, int l) {
  if (ISNAN(n)) Rcpp::stop("missing value where TRUE/FALSE needed");
  if (n >= l) {
    Prod a, b;
    for (int j = 0; j < l; j++) a.mul(n - (double) j);
    for (int j = 0; j < l; j++) b.mul(pi_hat - (double) j / n);
    return r_pow(n, (double) l) / a.value() * b.value();
  }
  return r_pow(pi_hat, (double) l);
}

// theta_lc(): t are the four coefficients, theta the estimates
// (arm 1 theta, arm 1 theta^2, arm 2 theta, arm 2 theta^2), n the sizes
// (n1, n1, n2, n2).
inline double theta_lc(const double* t, const double* theta_hat, const double* n,
                       double n_power, bool linear_comb = true) {
  double theta[4];
  for (int j = 0; j < 4; j++) theta[j] = theta_hat[j] / r_pow(n[j], n_power);
  if (!linear_comb) return t[0] * theta[0] * theta[2];
  Sum total;
  for (int j = 0; j < 4; j++) total.add(t[j] * theta[j]);
  return total.value();
}

// VARIANCE_COEFFICIENTS of R/moments.R.
const double VARIANCE_COEFFICIENTS[6][4] = {{4, 0, 0, 0},   {0, 2, 0, 2},     {1, -6, 1, -6},
                                            {1, -4, 1, -4}, {-2, 10, -2, 10}, {1, -6, 1, -6}};

inline double tnew_p(const Studies& s) {
  std::size_t k = s.k();
  dvec n_i(k);
  for (std::size_t i = 0; i < k; i++) n_i[i] = s.n1[i] + s.n2[i];
  double n = r_sum(n_i);
  dvec d1(k), d2(k), xi_hat(k);
  Sum xs;
  for (std::size_t i = 0; i < k; i++) {
    d1[i] = (1 - n_i[i] / n) * (n_i[i] / (s.n1[i] - 1));
    d2[i] = (1 - n_i[i] / n) * (n_i[i] / (s.n2[i] - 1));
    double p1 = s.x1[i] / s.n1[i];
    double p2 = s.x2[i] / s.n2[i];
    xi_hat[i] = p1 - p2;
    xs.add(n_i[i] * xi_hat[i]);
  }
  double xi_bar = xs.value() / n;

  // theta[i][]: arm 1 theta, arm 1 theta^2, arm 2 theta, arm 2 theta^2.
  std::vector<std::vector<double> > theta(k, dvec(4));
  Sum first, second;
  for (std::size_t i = 0; i < k; i++) {
    double p1 = s.x1[i] / s.n1[i];
    double p2 = s.x2[i] / s.n2[i];
    double e1[4], e2[4];
    for (int l = 1; l <= 4; l++) {
      e1[l - 1] = pi_mom(p1, s.n1[i], l);
      e2[l - 1] = pi_mom(p2, s.n2[i], l);
    }
    theta[i][0] = e1[0] - e1[1];
    theta[i][1] = e1[1] - 2 * e1[2] + e1[3];
    theta[i][2] = e2[0] - e2[1];
    theta[i][3] = e2[1] - 2 * e2[2] + e2[3];
    double var_xi_hat = theta[i][0] / s.n1[i] + theta[i][2] / s.n2[i];
    first.add(n_i[i] * r_pow(xi_hat[i] - xi_bar, 2));
    second.add(n_i[i] * (1 - n_i[i] / n) * var_xi_hat);
  }
  double t_xi = first.value() - second.value();

  Sum parts[3];
  for (std::size_t i = 0; i < k; i++) {
    const double (*coef)[4] = VARIANCE_COEFFICIENTS;
    double u[7][4];
    for (int m = 0; m < 3; m++) {
      for (int j = 0; j < 4; j++) u[m][j] = coef[m][j] * r_pow(n_i[i], 2);
    }
    for (int m = 3; m < 6; m++) {
      for (int j = 0; j < 2; j++) u[m][j] = coef[m][j] * r_pow(d1[i], 2);
      for (int j = 2; j < 4; j++) u[m][j] = coef[m][j] * r_pow(d2[i], 2);
    }
    for (int j = 0; j < 4; j++) {
      u[6][j] = coef[5][j] * (-2 * r_pow(n_i[i], 2)) * (1 - n_i[i] / n);
    }
    double sizes[4] = {s.n1[i], s.n1[i], s.n2[i], s.n2[i]};
    const double* th = theta[i].data();
    parts[0].add(theta_lc(u[0], th, sizes, 1, false) + theta_lc(u[1], th, sizes, 2) +
                 theta_lc(u[2], th, sizes, 3));
    parts[1].add(theta_lc(u[3], th, sizes, 1) + theta_lc(u[4], th, sizes, 2) +
                 theta_lc(u[5], th, sizes, 3));
    parts[2].add(theta_lc(u[6], th, sizes, 3));
  }
  double variance = parts[0].value() + parts[1].value() + parts[2].value();
  double ts = t_xi / r_sqrt(variance);
  return upper_pnorm(ts);
}

// ----- p_values() before rounding -----

// The eight p-values in the order of TEST_NAMES; a test without a p-value
// gives a missing value.
inline void raw_p_values(const Studies& s, double* p) {
  Q q = qwls(s);
  p[0] = q.p_value;
  p[1] = zwls_p(q);
  p[2] = zlwls_p(q);
  p[3] = zwlsr_p(q);
  p[4] = zv_p(s);
  p[5] = zk_p(s);
  p[6] = qs_p(s);
  p[7] = tnew_p(s);
}

}  // namespace riskdiff

#endif
