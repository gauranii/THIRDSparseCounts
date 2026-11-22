# -----------------------------------------------------------------------------
# File:    python/tests/test_setup.py
# Paper:   Park and Gauran (2019). Testing the homogeneity of risk differences
#          with sparse count data. Statistics 53(6):1306-1328.
# Purpose: Unit tests of riskdiff/setup.py: paths, the command line parser
#          and the table writers.
# Usage:   python -m pytest python/tests
# -----------------------------------------------------------------------------
import os

import pandas as pd
import pytest

from riskdiff import setup


def test_settings_of_the_paper():
    assert setup.PAPER["seed"] == 8791
    assert setup.PAPER["alpha"] == 0.05
    assert setup.PAPER["B"] == 10000


def test_project_paths(monkeypatch):
    paths = setup.project_paths("/repo", "/out")
    assert paths["data"] == "/repo/data" and paths["archive"] == "/repo/archive"
    assert paths["results"] == "/out/results" and paths["figures"] == "/out/figures"
    monkeypatch.setenv("RISKDIFF_OUTPUT", "/elsewhere")
    assert setup.project_paths("/repo")["results"] == "/elsewhere/results"
    assert os.path.isdir(setup.PATHS["data"])


def test_output_file_creates_the_folder(tmp_path):
    folder = str(tmp_path / "results")
    assert setup.output_file(folder, "a.csv") == os.path.join(folder, "a.csv")
    assert os.path.isdir(folder)


def test_script_header(tmp_path):
    script = os.path.join(setup.REPO_ROOT, "python", "scripts", "table6_pvalues.py")
    header = setup.script_header(script)
    assert header[0].split() == ["File:", "python/scripts/table6_pvalues.py"]
    assert any(line.startswith("Usage:") for line in header)
    plain = tmp_path / "plain.py"
    plain.write_text("x = 1\n")
    assert setup.script_header(str(plain)) == []


def test_parse_args(capsys):
    defaults = setup.simulation_options()
    assert defaults == {"rerun": False, "B": 10000, "cores": 2}
    opts = setup.parse_args(defaults, ["--rerun", "--B=200", "--cores=1"])
    assert opts == {"rerun": True, "B": 200, "cores": 1}
    assert setup.parse_args(defaults, []) == defaults
    for args, message in [(["--other=1"], "unknown argument"), (["--B"], "needs a value"),
                          (["--rerun=1"], "takes no value"), (["B=3"], "must look like")]:
        with pytest.raises(SystemExit, match=message):
            setup.parse_args(defaults, args)
    with pytest.raises(SystemExit, match="unknown argument"):
        setup.parse_args(None, ["--rerun"])
    script = os.path.join(setup.REPO_ROOT, "python", "scripts", "table6_pvalues.py")
    with pytest.raises(SystemExit) as stop:
        setup.parse_args(defaults, ["--help"], script)
    assert stop.value.code == 0
    assert "Usage:" in capsys.readouterr().out


def test_table_cells():
    table = pd.DataFrame({"a": ["x", None], "b": [10, 0.0556], "c": [float("nan"), 3]})
    assert setup.table_cells(table) == [["a", "b", "c"], ["x", "10", "NA"], ["NA", "0.0556", "3"]]


def test_write_csv_quotes_cells_with_commas(tmp_path):
    file = str(tmp_path / "t.csv")
    setup.write_csv(pd.DataFrame({"n1": ["a, b", 'say "x"'], "k": [1, 2.5]}), file)
    with open(file) as handle:
        assert handle.read().splitlines() == ["n1,k", '"a, b",1', '"say ""x""",2.5']
    assert list(pd.read_csv(file)["n1"]) == ["a, b", 'say "x"']


def test_print_table_aligns_the_columns(capsys):
    setup.print_table(pd.DataFrame({"Study": ["a", "long name"], "p": ["0.1", "0.25"]}))
    assert capsys.readouterr().out.splitlines() == ["Study         p", "a           0.1",
                                                    "long name  0.25"]


def test_log_message(capsys):
    setup.log_message("wrote %s", "file.csv")
    assert capsys.readouterr().out.endswith("- wrote file.csv\n")
