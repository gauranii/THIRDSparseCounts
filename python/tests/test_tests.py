# -----------------------------------------------------------------------------
# File:    python/tests/test_tests.py
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328.
# Purpose: Unit tests of riskdiff/tests.py: each test on tables with answers
#          worked out by hand, the edge cases, and, with the marker
#          against_r, equality with R on 1000 random tables.
# Usage:   python -m pytest python/tests
# -----------------------------------------------------------------------------
import math

import numpy as np
import pytest
from conftest import SMALL, random_table, run_r

from riskdiff import tests as t
from riskdiff.moments import var_d
from riskdiff.rmath import QNORM_975, pf_upper, pnorm_upper


def test_risk_differences():
    d = t.risk_differences([1, 2, 3], [2, 2, 2], [10, 10, 10], [10, 10, 10])
    assert np.allclose(d["y"], [-0.1, 0, 0.1])
    assert np.allclose(d["theta1"], [0.09, 0.16, 0.21])
    assert np.allclose(d["theta2"], [0.16] * 3)
    assert np.allclose(d["w"], np.array([0.25, 0.32, 0.37]) / 9)


def test_p_if_df_is_missing_without_degrees_of_freedom():
    assert t.p_if_df(lambda v: v / 10, 3) == 0.3
    assert math.isnan(t.p_if_df(lambda v: 1, 0))
    assert math.isnan(t.p_if_df(lambda v: 1, -1))


def test_qwls_matches_the_hand_computation():
    q = t.qwls(*SMALL)
    assert q["statistic"] == pytest.approx(1710 / 2909, rel=1e-13)
    assert q["df"] == 2
    assert q["p_value"] == pytest.approx(math.exp(-(1710 / 2909) / 2), rel=1e-13)
    assert q["terms"].sum() == pytest.approx(q["statistic"])


def test_qwls_is_zero_for_equal_differences():
    q = t.qwls([10, 20], [5, 10], [100, 200], [100, 200])
    assert q["statistic"] == pytest.approx(0, abs=1e-30)
    assert q["p_value"] == pytest.approx(1)


def test_qwls_leaves_out_studies_with_zero_variance():
    q = t.qwls([1, 2, 3, 0], [2, 2, 2, 0], [10, 10, 10, 50], [10, 10, 10, 60])
    assert q["df"] == 2
    assert q["statistic"] == pytest.approx(1710 / 2909, rel=1e-13)
    none = t.qwls([0, 0], [0, 0], [10, 10], [10, 10])
    assert none["df"] == -1 and math.isnan(none["p_value"])


def test_floored_square():
    assert t.floored_square(2.0) == 4.0
    assert t.floored_square(-3.0) == 10e-16
    assert t.floored_square(0.0) == 0.0
    assert math.isnan(t.floored_square(math.nan))


def test_zwls_normalises_q():
    z = t.zwls({"statistic": np.float64(6.0), "df": 2})
    assert z["statistic"] == 4.0
    assert z["p_value"] == pf_upper(4.0, 1, 2)
    low = t.zwls({"statistic": np.float64(1.0), "df": 2})
    assert low["statistic"] == 10e-16 and low["p_value"] == pytest.approx(1, abs=1e-6)
    none = t.zwls({"statistic": np.float64(0.0), "df": -1})
    assert math.isnan(none["statistic"]) and math.isnan(none["p_value"])
    assert math.isnan(t.zwls({"statistic": np.float64(0.0), "df": 0})["p_value"])


def test_zlwls_is_the_log_transformation():
    z = t.zlwls({"statistic": np.float64(2.0), "df": 2})
    assert z["statistic"] == pytest.approx(0.5)
    assert z["p_value"] == pytest.approx(pnorm_upper(0.5))
    assert t.zlwls({"statistic": np.float64(0.0), "df": 2})["p_value"] == 1.0
    assert math.isnan(t.zlwls({"statistic": np.float64(0.0), "df": 0})["p_value"])


def test_zwlsr_matches_the_hand_computation():
    z = t.zwlsr([1, 2, 3], [2, 2, 2], [10, 10, 10], [10, 10, 10])
    assert z["statistic"] == pytest.approx(0.9995673049526503, rel=1e-12)
    assert z["df"] == 2
    assert z["p_value"] == pf_upper(z["statistic"], 1, 2)


def test_zk_matches_the_hand_computation():
    z = t.zk([1, 2, 3], [2, 2, 2], [10, 10, 10], [10, 10, 10])
    assert z["statistic"] == pytest.approx((19 / 9) ** 2 / (43 / 27), rel=1e-12)
    assert z["df"] == 2
    assert z["p_value"] == pf_upper(z["statistic"], 1, 2)


def test_zv_follows_its_formula_and_floors_a_negative_statistic():
    x1, x2 = np.array([1.0, 2, 9]), np.array([2.0, 2, 2])
    n1, n2 = np.array([10.0, 12, 14]), np.array([11.0, 10, 15])
    p1, p2 = x1 / n1, x2 / n2
    t1, t2 = p1 * (1 - p1), p2 * (1 - p2)
    w = t1 / (n1 - 1) + t2 / (n2 - 1)
    a = (t1 * (1 + 3 * t1 * (n1 - 2)) / n1 ** 3 + t2 * (1 + 3 * t2 * (n2 - 2)) / n2 ** 3
         + 6 * t1 * t2 / (n1 * n2) - (t1 / n1 + t2 / n2) ** 2)
    y = p1 - p2
    tau = np.sum(y / w) / np.sum(1 / w)
    z = np.sum(((y - tau) ** 2 - w) / a) / np.sqrt(np.sum(((y - tau) ** 2 - w) ** 2 / a ** 2))
    assert z > 0
    result = t.zv(x1, x2, n1, n2)
    assert result["statistic"] == pytest.approx(z ** 2, rel=1e-12)
    assert result["p_value"] == pytest.approx(pf_upper(z ** 2, 1, 2), rel=1e-12)

    equal = t.zv([10, 20, 30], [5, 10, 15], [100, 200, 300], [100, 200, 300])
    assert equal["statistic"] == 10e-16 and equal["p_value"] == pytest.approx(1, abs=1e-6)
    none = t.zv([0, 0], [0, 0], [10, 10], [10, 10])
    assert math.isnan(none["statistic"]) and math.isnan(none["p_value"])


def test_wilson_limits():
    limits = t.wilson_limits([5, 0, 10], [10, 10, 10])
    assert limits["lower"][0] == pytest.approx(0.2366, abs=1e-4)
    assert limits["upper"][0] == pytest.approx(0.7634, abs=1e-4)
    assert limits["lower"][1] == 0
    assert limits["upper"][1] == pytest.approx(QNORM_975 ** 2 / (10 + QNORM_975 ** 2))
    assert limits["upper"][2] == pytest.approx(1)


def test_qs_follows_its_formula():
    x1, x2 = np.array([1.0, 2, 9]), np.array([2.0, 2, 2])
    n1, n2 = np.array([10.0, 12, 14]), np.array([11.0, 10, 15])
    l1, l2 = t.wilson_limits(x1, n1), t.wilson_limits(x2, n2)
    a = np.maximum(l1["lower"] * (1 - l1["lower"]) / n1 + l2["upper"] * (1 - l2["upper"]) / n2,
                   l2["lower"] * (1 - l2["lower"]) / n2 + l1["upper"] * (1 - l1["upper"]) / n1)
    y = x1 / n1 - x2 / n2
    q = np.sum((y - np.sum(y / a) / np.sum(1 / a)) ** 2 / a)
    result = t.qs(x1, x2, n1, n2)
    assert result["statistic"] == pytest.approx(q, rel=1e-12)
    assert result["df"] == 2
    assert result["p_value"] == pytest.approx(math.exp(-q / 2), rel=1e-12)
    assert t.qs([10, 20], [5, 10], [100, 200], [100, 200])["statistic"] == pytest.approx(0, abs=1e-30)


def test_tnew_is_t_over_the_root_of_its_variance():
    x1, x2, n1, n2 = random_table(1)
    parts = var_d(x1, x2, n1, n2)
    result = t.tnew(x1, x2, n1, n2)
    assert result["statistic"] == pytest.approx(parts["t_xi"] / math.sqrt(parts["d"].sum()), rel=1e-12)
    assert result["p_value"] == pnorm_upper(result["statistic"])
    swapped = t.tnew(x2, x1, n2, n1)  # the arms can be exchanged
    assert swapped["statistic"] == pytest.approx(result["statistic"], rel=1e-10)


def test_test_results_and_all_tests_list_the_eight_tests():
    results = t.test_results(*SMALL)
    assert list(results) == t.TEST_NAMES
    table = t.all_tests(*SMALL)
    assert list(table["test"]) == t.TEST_NAMES
    assert table["statistic"][0] == pytest.approx(1710 / 2909, rel=1e-13)
    assert table["p_value"][5] == results["ZK"]["p_value"]


def test_p_values_rounds_and_marks_missing():
    p = t.p_values(*SMALL)
    assert len(p) == 8
    assert p[0] == 0.7453
    one = dict(zip(t.TEST_NAMES, t.p_values([1, 0, 0], [2, 0, 0], [10, 10, 10], [10, 10, 10])))
    assert all(math.isnan(one[name]) for name in ["QWLS", "ZWLS", "ZV", "ZWLSR"])
    assert not math.isnan(one["ZK"]) and not math.isnan(one["Qs"])
    none = t.p_values([0, 0, 0], [0, 0, 0], [10, 10, 10], [10, 10, 10])
    assert np.isnan(none).any()


@pytest.mark.against_r
def test_p_values_equal_r_on_1000_random_tables():
    tables = [random_table(seed) for seed in range(1, 1001)]
    code = ('source("R/setup.R"); con <- file("stdin"); lines <- readLines(con);'
            'for (line in lines) { v <- as.numeric(strsplit(line, " ")[[1]]); k <- length(v) / 4;'
            'p <- p_values(v[1:k], v[k + 1:k], v[2 * k + 1:k], v[3 * k + 1:k]);'
            'cat(sprintf("%.4f", p), "\\n") }')
    import subprocess
    from conftest import ROOT
    text = "\n".join(" ".join("%d" % a for a in np.concatenate(table)) for table in tables)
    done = subprocess.run(["Rscript", "-e", code], cwd=ROOT, input=text + "\n",
                          capture_output=True, text=True, check=True)
    r_lines = done.stdout.split("\n")[:-1]
    assert len(r_lines) == 1000
    different = 0
    for table, line in zip(tables, r_lines):
        ours = ["NA" if math.isnan(v) else "%.4f" % v for v in t.p_values(*table)]
        different += ours != line.split()
    assert different == 0
