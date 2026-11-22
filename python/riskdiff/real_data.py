# -----------------------------------------------------------------------------
# File:    python/riskdiff/real_data.py
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328.
#          Tables 3 to 6.
# Purpose: The three meta-analyses of the paper: read the study data, lay
#          them out as Tables 3 to 5, and compute the p-values of the eight
#          tests on each (Table 6).
# Inputs:  data/niel_weise.csv, data/hornbuckle.csv, data/pursnani.csv.
# Outputs: None.
# Usage:   from riskdiff.real_data import table6_pvalues; table6_pvalues(PATHS)
# Source:  R/real_data.R.
# -----------------------------------------------------------------------------
import os

import pandas as pd

from .tests import TEST_NAMES, p_values

# The data sets in the order of Tables 3, 4, 5, with the arm names the paper
# prints and the row labels of Table 6.
STUDY_DATA = {
    "niel_weise": {"table": 3, "label": "Niel-Weise et al.", "arms": ["Treatment", "Control"]},
    "hornbuckle": {"table": 4, "label": "Hornbuckle et al.",
                   "arms": ["EFM given", "EFM not given"]},
    "pursnani": {"table": 5, "label": "Pursnani et al.", "arms": ["PCI", "OMT"]},
}

# Order of the columns of Table 6.
TABLE6_TESTS = ["Tnew", "QWLS", "ZWLS", "ZLWLS", "ZV", "ZK", "ZWLSR", "Qs"]

_COLUMNS = ["study", "events_treatment", "n_treatment", "events_control", "n_control"]


def read_study_data(name, paths):
    """Read one of the data sets.

    Parameters: name ("niel_weise", "hornbuckle" or "pursnani"), paths
    (project paths).
    Returns: data frame: study, events_treatment, n_treatment,
    events_control, n_control.
    """
    if name not in STUDY_DATA:
        raise ValueError(f"unknown data set: {name}")
    data = pd.read_csv(os.path.join(paths["data"], f"{name}.csv"), dtype={"study": str})
    if list(data.columns) != _COLUMNS:
        raise ValueError(f"unexpected columns in {name}.csv")
    data[_COLUMNS[1:]] = data[_COLUMNS[1:]].astype(float)
    return data


def study_table(name, data):
    """A data set laid out as in the paper: events/total per arm.

    Parameters: name (name of the data set), data (data frame of
    `read_study_data()`).
    Returns: data frame: Study and one column per arm, named as in the paper.
    """
    arms = STUDY_DATA[name]["arms"]
    return pd.DataFrame({
        "Study": data["study"],
        arms[0]: ["%d/%d" % pair for pair in zip(data["events_treatment"], data["n_treatment"])],
        arms[1]: ["%d/%d" % pair for pair in zip(data["events_control"], data["n_control"])]})


def study_pvalues(data):
    """P-values of the eight tests on one data set.

    Parameters: data (data frame of `read_study_data()`).
    Returns: dict (TEST_NAMES) of p-values rounded to four decimals.
    """
    p = p_values(data["events_treatment"].to_numpy(), data["events_control"].to_numpy(),
                 data["n_treatment"].to_numpy(), data["n_control"].to_numpy())
    return dict(zip(TEST_NAMES, p))


def table6_pvalues(paths):
    """Table 6: p-values of the eight tests on the three data sets.

    Parameters: paths (project paths).
    Returns: data frame with one row per data set: Study data and the
    p-values with four decimals (text), in the order of TABLE6_TESTS.
    """
    rows = []
    for name, info in STUDY_DATA.items():
        p = study_pvalues(read_study_data(name, paths))
        rows.append({"Study data": info["label"], **{t: "%.4f" % p[t] for t in TABLE6_TESTS}})
    return pd.DataFrame(rows)
