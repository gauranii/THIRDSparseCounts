# -----------------------------------------------------------------------------
# File:    python/tests/test_real_data.py
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328.
# Purpose: Unit tests of riskdiff/real_data.py: the three data sets, their
#          layout, and Table 6.
# Usage:   python -m pytest python/tests
# -----------------------------------------------------------------------------
import pytest

from riskdiff.real_data import (STUDY_DATA, TABLE6_TESTS, read_study_data, study_pvalues,
                                study_table, table6_pvalues)
from riskdiff.setup import PATHS
from riskdiff.tests import TEST_NAMES


def test_read_study_data_reads_the_three_data_sets():
    assert len(read_study_data("niel_weise", PATHS)) == 18
    assert len(read_study_data("hornbuckle", PATHS)) == 7
    data = read_study_data("pursnani", PATHS)
    assert len(data) == 9
    assert list(data.columns) == ["study", "events_treatment", "n_treatment", "events_control",
                                  "n_control"]
    assert data["n_treatment"].dtype == float
    assert data["events_treatment"].sum() == 270 and data["n_control"].sum() == 3131
    with pytest.raises(ValueError, match="unknown data set"):
        read_study_data("other", PATHS)


def test_study_table_prints_events_over_totals():
    table = study_table("hornbuckle", read_study_data("hornbuckle", PATHS))
    assert list(table.columns) == ["Study", "EFM given", "EFM not given"]
    assert table["EFM given"][5] == "10/45880"
    assert table["EFM not given"][5] == "45/66208"
    table = study_table("pursnani", read_study_data("pursnani", PATHS))
    assert table["Study"][8] == "COURAGE (5 years) 2007"
    assert table["PCI"][8] == "85/1149"


def test_study_pvalues_names_the_eight_tests():
    p = study_pvalues(read_study_data("pursnani", PATHS))
    assert list(p) == TEST_NAMES
    assert p["Tnew"] == 0.0334 and p["QWLS"] == 0.0593


def test_table6_pvalues_gives_the_p_values_of_the_paper():
    table = table6_pvalues(PATHS)
    assert list(table.columns) == ["Study data"] + TABLE6_TESTS
    assert list(table["Study data"]) == [d["label"] for d in STUDY_DATA.values()]
    published = [
        ["0.0000", "0.0006", "0.0004", "0.0023", "0.3683", "0.1920", "0.1804", "0.0666"],
        ["0.0034", "0.0015", "0.0043", "0.0063", "1.0000", "0.2055", "0.1695", "0.6089"],
        ["0.0334", "0.0593", "0.1186", "0.0660", "1.0000", "0.7072", "0.4046", "0.0831"]]
    assert table[TABLE6_TESTS].values.tolist() == published
