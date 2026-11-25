# Verification scripts

Scripts written by verification agents on 2026-11-24 and copied here from the
session scratchpad so the evidence cited in `reports/claims.md` is kept. They are
kept as run, not tidied: paths still point at the scratchpad they ran in, and
outputs (other than those copied to `results/`) were not kept. Run from the
repository root so `.Rprofile` loads the pinned lme4.

- `lme4_audit/`: audit of `R/06_fit_spec.R` under lme4 2.0.6 (workflow
  wf_2799593f-8aa). Synthetic data only. Claims row: "lme4 2.0.6 against the
  code's validation version".
- `baseline/`: verification of the baseline IBYR_01 (workflow wf_dfc0849b-62b).
  `verify_baseline.R` (per imputation, project functions; output
  `results/baseline_per_imputation.csv`), `reimpl_baseline.R` (independent
  reimplementation), `table1_full.R` (all Table 1 terms), `compare_to_07.R`.
  Claims rows: "Baseline verification", "Baseline against all of Table 1".
- `multiverse/`: verification of the 48-specification multiverse (workflow
  wf_655b2d9a-dff). `refit_common.R`, `refit_cc.R` and `refit_mi.R` refit
  complete-case IBYR_25, 30, 31, 37, 43 and imputed IBYR_02, 03, 04, 05, 12
  without the project's fitting code; `audit_results.R` recomputes p, CI and N
  for all 48 rows; `a02_d06_refit.R` and `pair_deltas.R` check the a02 and d06
  options. Aggregate outputs (comparisons with the results file and
  per-imputation estimates; no respondent data) are in `multiverse/out/`.
  Claims row: "Multiverse verification".

`results/imputation_run_pvgpu2.log` is the log of the `R/05_impute.R` run on
pvgpu2 (2026-11-23, 16:15 to 17:28).
