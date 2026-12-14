{
  description = "RiskDiffHomogeneity: code for Park and Gauran (2019), Statistics 53(6):1306-1328";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/f3aa7d3d72c2bc66e0f30f4262d7ec2e33c9eab2";

  outputs =
    { self, nixpkgs }:
    let
      lib = nixpkgs.lib;
      systems = [
        "aarch64-darwin"
        "aarch64-linux"
        "x86_64-linux"
      ];
      forEachSystem = f: lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});

      # R with the packages the scripts load: ggplot2 draws Figures 1 to 3,
      # testthat runs the unit tests, Rcpp compiles the C++ files of
      # rcpp/src/.
      rEnv =
        pkgs:
        pkgs.rWrapper.override {
          packages = with pkgs.rPackages; [
            ggplot2
            testthat
            Rcpp
          ];
        };

      # Python with the packages of python/riskdiff; numba compiles the
      # random number generator.
      pyEnv =
        pkgs:
        pkgs.python3.withPackages (
          ps: with ps; [
            numpy
            scipy
            pandas
            matplotlib
            numba
            pytest
          ]
        );

      # One command per table and figure of the paper.
      scripts = {
        table1 = "table1_settings";
        table3 = "table3_niel_weise";
        table4 = "table4_hornbuckle";
        table5 = "table5_pursnani";
        table6 = "table6_pvalues";
        fig1 = "fig1_size_exponential";
        fig2 = "fig2_size_step25";
        fig3 = "fig3_size_step5";
        tables7-15 = "tables7_15_power";
      };

      # Run the scripts from the flake source; results/ and figures/ are
      # written to the directory the command is started in.
      runner =
        pkgs: name: names:
        pkgs.writeShellScript "riskdiff-${name}" ''
          set -euo pipefail
          export RISKDIFF_OUTPUT="''${RISKDIFF_OUTPUT:-$PWD}"
          cd ${self}
          for script in ${lib.concatStringsSep " " names}; do
            ${rEnv pkgs}/bin/Rscript "scripts/$script.R" "$@"
          done
        '';
      app = pkgs: name: names: {
        type = "app";
        program = "${runner pkgs name names}";
        meta.description = "Build ${name} of the paper";
      };

      # The same commands with the Python scripts, as py-<name>.
      pyRunner =
        pkgs: name: names:
        pkgs.writeShellScript "riskdiff-py-${name}" ''
          set -euo pipefail
          export RISKDIFF_OUTPUT="''${RISKDIFF_OUTPUT:-$PWD}"
          export PYTHONDONTWRITEBYTECODE=1
          cd ${self}
          for script in ${lib.concatStringsSep " " names}; do
            ${pyEnv pkgs}/bin/python "python/scripts/$script.py" "$@"
          done
        '';
      pyApp = pkgs: name: names: {
        type = "app";
        program = "${pyRunner pkgs name names}";
        meta.description = "Build ${name} of the paper with the Python scripts";
      };

      # The same commands with the Rcpp scripts, as rcpp-<name>. The C++
      # files are compiled on the first run (R calls the compiler it was
      # built with, through make) and kept in the temporary folder of the
      # machine, or in RISKDIFF_RCPP_CACHE.
      compilerPath = pkgs: "${pkgs.gnumake}/bin:${pkgs.stdenv.cc}/bin";
      rcppRunner =
        pkgs: name: names:
        pkgs.writeShellScript "riskdiff-rcpp-${name}" ''
          set -euo pipefail
          export RISKDIFF_OUTPUT="''${RISKDIFF_OUTPUT:-$PWD}"
          export PATH=${compilerPath pkgs}:$PATH
          cd ${self}
          for script in ${lib.concatStringsSep " " names}; do
            ${rEnv pkgs}/bin/Rscript "rcpp/scripts/$script.R" "$@"
          done
        '';
      rcppApp = pkgs: name: names: {
        type = "app";
        program = "${rcppRunner pkgs name names}";
        meta.description = "Build ${name} of the paper with the Rcpp scripts";
      };

      # The unit tests: testthat over tests/testthat/ and
      # rcpp/tests/testthat/, and pytest over python/tests/. The Python tests
      # that compare with R (marker against_r) are chosen with the arguments
      # of unit_python.
      unitTests = pkgs: ''
        export PYTHONDONTWRITEBYTECODE=1
        export PATH=${rEnv pkgs}/bin:${pyEnv pkgs}/bin:${compilerPath pkgs}:$PATH
        unit_r() { Rscript tests/testthat.R; }
        unit_rcpp() { Rscript rcpp/tests/testthat.R; }
        unit_python() { python -m pytest -p no:cacheprovider python/tests "$@"; }
      '';

      # The text `nix run .#help` prints: every command of the flake.
      helpText =
        let
          row =
            command: text:
            "  nix run .#${command}${lib.fixedWidthString (16 - builtins.stringLength command) " " ""}${text}";
          rows = lib.mapAttrsToList (name: script: row name "scripts/${script}.R") scripts;
          pyRows = lib.mapAttrsToList (name: script: row "py-${name}" "python/scripts/${script}.py") scripts;
          rcppRows = lib.mapAttrsToList (
            name: script: row "rcpp-${name}" "rcpp/scripts/${script}.R"
          ) scripts;
        in
        lib.concatStringsSep "\n" (
          [
            "RiskDiffHomogeneity: code of Park and Gauran (2019), Statistics 53(6):1306-1328"
            ""
            "One command per table and figure of the paper (R):"
          ]
          ++ rows
          ++ [
            (row "all" "every table and figure")
            ""
            "The same outputs with the Python scripts:"
          ]
          ++ pyRows
          ++ [
            (row "py-all" "every table and figure")
            ""
            "The same outputs with the Rcpp scripts (the simulation in C++):"
          ]
          ++ rcppRows
          ++ [
            (row "rcpp-all" "every table and figure")
            ""
            "Other commands:"
            (row "test" "unit tests of R/, rcpp/src/ and python/riskdiff/ in the current directory")
            (row "versions" "print the software versions")
            (row "help" "print this list (also: nix run . -- --help)")
            "  nix flake check           build every output, compare it with the paper and R with Python and Rcpp, run the unit tests"
            "  nix develop               a shell with the same R and Python"
            ""
            "Results are written to results/ and figures/ of the current directory (or of RISKDIFF_OUTPUT)."
            "Every command takes --help after -- (print what its script reads, writes and accepts)."
            "The figure and power commands read the stored simulation runs in archive/; they take"
            "  --rerun      recompute the simulation blocks (seed 8791) instead"
            "  --B=10000    replications per grid value"
            "  --cores=2    blocks computed at the same time"
            "for example: nix run .#fig1 -- --rerun --B=200"
            "The test command passes its arguments to pytest."
          ]
        );

      helpApp = pkgs: {
        type = "app";
        program = "${pkgs.writeShellScript "riskdiff-help" ''
          printf '%b\n' "${helpText}"
        ''}";
        meta.description = "List every command";
      };
    in
    {
      devShells = forEachSystem (pkgs: {
        default = pkgs.mkShell {
          packages = [
            (rEnv pkgs)
            (pyEnv pkgs)
          ];
        };
      });

      apps = forEachSystem (
        pkgs:
        lib.mapAttrs (name: script: app pkgs name [ script ]) scripts
        // lib.mapAttrs' (name: script: lib.nameValuePair "py-${name}" (pyApp pkgs name [ script ])) scripts
        // lib.mapAttrs' (
          name: script: lib.nameValuePair "rcpp-${name}" (rcppApp pkgs name [ script ])
        ) scripts
        // {
          all = app pkgs "all" (lib.attrValues scripts);
          py-all = pyApp pkgs "all" (lib.attrValues scripts);
          rcpp-all = rcppApp pkgs "all" (lib.attrValues scripts);
          versions = {
            type = "app";
            program = "${pkgs.writeShellScript "riskdiff-versions" ''
              export PATH=${rEnv pkgs}/bin:${pyEnv pkgs}/bin:$PATH
              cd ${self}
              exec bash checks/versions.sh "$@"
            ''}";
            meta.description = "Print the software versions";
          };
          test = {
            type = "app";
            program = "${pkgs.writeShellScript "riskdiff-test" ''
              set -euo pipefail
              ${unitTests pkgs}
              unit_r
              unit_rcpp
              unit_python "$@"
            ''}";
            meta.description = "Run the unit tests of the R, the Rcpp and the Python code in the current directory";
          };
          help = helpApp pkgs;
          # `nix run . -- --help` prints the same list.
          default = helpApp pkgs;
        }
      );

      checks = forEachSystem (pkgs: {
        # Build every table and figure with the default settings and compare
        # each with the paper; the result is the comparison
        # (checks/RESULTS.md).
        outputs =
          pkgs.runCommand "riskdiff-outputs"
            {
              nativeBuildInputs = [
                (rEnv pkgs)
                pkgs.python3
              ];
            }
            ''
              export HOME=$TMPDIR RISKDIFF_OUTPUT=$TMPDIR
              cd ${self}
              bash checks/run_checks.sh $TMPDIR/RESULTS.md || { cat $TMPDIR/RESULTS.md; exit 1; }
              cp $TMPDIR/RESULTS.md $out
            '';

        # The unit tests of every function in R/ (testthat, tests/testthat/).
        unit-r = pkgs.runCommand "riskdiff-unit-r" { } ''
          export HOME=$TMPDIR
          ${unitTests pkgs}
          cd ${self}
          unit_r | tee $TMPDIR/unit-r.txt
          cp $TMPDIR/unit-r.txt $out
        '';

        # The unit tests of the Rcpp version (testthat, rcpp/tests/testthat/):
        # every C++ function of rcpp/src/ against its R function.
        unit-rcpp = pkgs.runCommand "riskdiff-unit-rcpp" { } ''
          export HOME=$TMPDIR RISKDIFF_RCPP_CACHE=$TMPDIR/compiled
          ${unitTests pkgs}
          cd ${self}
          unit_rcpp | tee $TMPDIR/unit-rcpp.txt
          cp $TMPDIR/unit-rcpp.txt $out
        '';

        # The unit tests of every function in python/riskdiff/ (pytest,
        # python/tests/), without the comparisons with R that checks.python
        # runs.
        unit-python = pkgs.runCommand "riskdiff-unit-python" { } ''
          export HOME=$TMPDIR NUMBA_CACHE_DIR=$TMPDIR/numba
          ${unitTests pkgs}
          cd ${self}
          unit_python -m "not against_r" | tee $TMPDIR/unit-python.txt
          cp $TMPDIR/unit-python.txt $out
        '';

        # Build the outputs with the R and with the Python scripts and
        # compare the two, rerun every simulation block with 100
        # replications in both, and compare the random numbers, the
        # p-values and the block counts of the Python code with R; the
        # result is the comparison (checks/PYTHON.md). Also compare the
        # software versions with those listed in README.md.
        python =
          pkgs.runCommand "riskdiff-python"
            {
              nativeBuildInputs = [
                (rEnv pkgs)
                (pyEnv pkgs)
              ];
            }
            ''
              export HOME=$TMPDIR NUMBA_CACHE_DIR=$TMPDIR/numba PYTHONDONTWRITEBYTECODE=1
              cd ${self}
              bash checks/check_python.sh $TMPDIR/work $TMPDIR/PYTHON.md \
                || { cat $TMPDIR/PYTHON.md; exit 1; }
              python -m pytest -p no:cacheprovider -m against_r python/tests
              bash checks/versions.sh --check
              cp $TMPDIR/PYTHON.md $out
            '';

        # Build every output with the R and with the Rcpp scripts and compare
        # the two, byte for byte, with the defaults of the scripts and with
        # every simulation block rerun (B = 200); the result is the comparison
        # (checks/RCPP.md, with the stored comparison of the full runs).
        rcpp = pkgs.runCommand "riskdiff-rcpp" { nativeBuildInputs = [ (rEnv pkgs) ]; } ''
          export HOME=$TMPDIR CORES=4 B=200
          export PATH=${compilerPath pkgs}:$PATH
          cd ${self}
          bash checks/check_rcpp.sh archive $TMPDIR/work $TMPDIR/RCPP.md $TMPDIR \
            || { cat $TMPDIR/RCPP.md; exit 1; }
          bash checks/check_rcpp.sh rerun $TMPDIR/work $TMPDIR/RCPP.md $TMPDIR \
            || { cat $TMPDIR/RCPP.md; exit 1; }
          cp $TMPDIR/RCPP.md $out
        '';
      });

      formatter = forEachSystem (pkgs: pkgs.nixfmt-rfc-style);
    };
}
