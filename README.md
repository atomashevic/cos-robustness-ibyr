# COS robustness study: IBYR

Bounded multiverse robustness analysis of one published result, for the Center for Open Science Replicability Project: Health Behavior (RP:HB). Paper ID **IBYR**. Analyst: Aleksandar Tomašević.

**Outcome report due: December 1, 2026** (to replications@cos.io, subject `[IBYR] Robustness Analysis Report`, .pdf or .docx, with all outputs).

## The focal result

Prati, G. (2023). The relationship between democracy and subjective well-being as a function of anti-democratic attitudes: a multilevel analysis of 78 countries worldwide. *Applied Research in Quality of Life*, 18, 2605 to 2618. https://doi.org/10.1007/s11482-023-10200-0

Table 1, life satisfaction column, row "Anti-democratic attitudes × level of democracy":

| b | SE | p | 95% CI |
| --- | --- | --- | --- |
| -0.23 | 0.08 | .002 | [-0.38, -0.09] |

Full description of the reported pipeline, with page references and ambiguities: [`docs/focal_result.md`](docs/focal_result.md).

## Status

| Step | Status |
| --- | --- |
| Proposal sent to COS | 2026-10-12 ([`docs/proposal.md`](docs/proposal.md)) |
| Proposal accepted | 2026-10-22 |
| Preregistration sent to COS | 2026-11-01 ([`docs/preregistration_draft.md`](docs/preregistration_draft.md)) |
| Preregistration reviewed and approved | 2026-11-02 (feedback: record the registered commit hash) |
| Registered on OSF | 2026-11-09, public, no embargo: https://osf.io/ma4g3/ (registered commit `5cb7ddf`) |
| Data downloaded | country-level sources 2026-11-16; ZA7505 v2.0.0 (the registered vintage, supplied by GESIS data services) 2026-11-23 ([`docs/data_sources.md`](docs/data_sources.md)) |
| Variable names verified against codebooks | done 2026-11-23, every entry cites a codebook or source-file page ([`config/variables.yaml`](config/variables.yaml)) |
| Data prepared, descriptives only (N, countries, missingness, omega) | done 2026-11-23: 131,846 respondents in 78 countries, as in the article; three-item omega 0.631 (article .63) ([`reports/claims.md`](reports/claims.md)) |
| Multiple imputation | done 2026-11-23: m = 20, 10 iterations, registered methods, 20 parallel workers |
| Baseline run and compared to Table 1 | done 2026-11-24 and independently verified: b = -0.258 (SE 0.092, p = .005) against -0.23 (0.08); the model used 130,623 respondents in 77 countries (Taiwan has no GDP value and is excluded) ([`results/baseline_comparison.csv`](results/baseline_comparison.csv), [`reports/claims.md`](reports/claims.md)) |
| 48 specifications run | done 2026-11-24 and independently verified: 48 of 48 converged ([`results/multiverse_results.csv`](results/multiverse_results.csv); summaries from `R/09_summarize_multiverse.R`; [`reports/claims.md`](reports/claims.md)) |
| Outcome report sent | due 2026-12-01 |

Deviations from the registered plan after commit `5cb7ddf` are logged in [`reports/deviations.md`](reports/deviations.md). Bug fixes in our own code and decisions about the computing environment are logged in [`reports/claims.md`](reports/claims.md).

## The multiverse

Five decisions are varied (3 × 2 × 2 × 2 × 2 = 48 specifications). Definitions live in [`config/specifications.yaml`](config/specifications.yaml); the grid is in [`results/spec_grid.csv`](results/spec_grid.csv).

| Code | Decision | Options |
| --- | --- | --- |
| d04 | Democracy measure | V-Dem EDI 2020 (orig) · V-Dem EDI at fieldwork year (2021 keeps 2020) · V-Dem LDI 2020 |
| a01 | Moderator scale items | strong leader + experts + army (orig) · strong leader + army |
| a02 | Contextual term | cluster-mean centered attitudes only (orig) · plus country mean at level 2 |
| d06 | Country controls | full set (orig) · without the three governance indicators |
| d02 | Missing data | multiple imputation (orig) · complete cases |

## Layout

```
config/        specifications.yaml (the five dimensions), variables.yaml (codebook mapping)
data/          raw/, external/, derived/   (all gitignored; see data/README.md)
docs/          focal result, proposal, preregistration draft, data sources
R/             numbered pipeline scripts, run in numeric order; fetch_wdi.R and tidy_worldbank.R prepare the
               World Bank files and run before 03; utils.R holds shared helpers
Rlib/          project R library holding only the pinned lme4 1.1.35.1 (gitignored; see Running)
reports/       claims ledger (claims.md) and deviations log (deviations.md)
results/       spec grid, descriptives, imputation log, baseline outputs, multiverse results and summaries
tests/         checks that run without data
verification/  scripts from the independent checks of lme4 and the baseline, kept as run: they use absolute
               paths of the session they ran in and do not rerun as is; lme4_audit/ checked lme4 2.0.6 (see its README)
.Rprofile      puts Rlib/ first on the library path
```

## Running

Run from the repository root. The runs so far used R 4.6.2.

```r
source("R/00_packages.R")          # installs missing packages into the user library, lme4 1.1.35.1 into Rlib/
```

Model runs use lme4 1.1.35.1, the version `R/06_fit_spec.R` was written and tested against. lme4 1.1-38 and later skip the gradient and Hessian convergence checks for models with more than 10,000 observations, which changes how fits are classified. The pinned copy lives in `Rlib/`, and `.Rprofile` puts it first on the library path, so run the scripts from the repository root and never with `--vanilla` or `--no-init-file`. `check_environment()` in `R/utils.R` stops the baseline and multiverse scripts under any other lme4.

```bash
Rscript R/01_build_spec_grid.R          # works now: writes results/spec_grid.csv
Rscript tests/test_spec_grid.R          # works now, no data needed
Rscript tests/test_fit_spec_simulated.R # works now: fitting code on simulated data
Rscript R/fetch_wdi.R                   # downloads WDI GDP per capita (archive release 2022 Sep)
Rscript R/tidy_worldbank.R              # converts the downloaded WGI and classification files
Rscript R/02_prepare_individual.R       # needs data/raw/ (Joint EVS/WVS)
Rscript R/03_prepare_country.R          # needs data/external/
Rscript R/04_build_analytic.R           # analytic sample + descriptives for the preregistration
OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1 Rscript R/05_impute.R   # multiple imputation, needs 21+ cores (see below)
Rscript R/07_run_baseline.R             # after registration: baseline vs Table 1, about 5 minutes
Rscript R/08_run_multiverse.R           # after registration: all 48 specifications, about 70 minutes
Rscript R/09_summarize_multiverse.R     # summary tables for the report, incl. excluded countries; fits no models
Rscript R/10_cos_results_file.R         # writes results/results_IBYR.csv in the COS Results File Specification
```

`R/06_fit_spec.R` holds the functions that fit one specification; the run scripts source it.

`R/05_impute.R` runs `mice::futuremice()` with 20 workers, one per imputation, so R must have at least 21 logical cores available, as counted by `parallelly::availableCores()` (which respects container, cgroup and job-scheduler limits); the script stops if fewer are available. The imputations depend on the seed and on the worker count, which is fixed in the script. One iteration of one imputation took about 9.5 minutes on one laptop core, so a serial run on the laptop would take about 31 hours. The run of 2026-11-23 on a 48-thread server (20 workers, one imputation each) took 1 hour 13 minutes, about 7.3 minutes per iteration (log: `results/imputation_run_pvgpu2.log`).

The baseline and multiverse scripts refuse to fit models until `registration.registered` is `true` and `registration.osf_url` is set in `config/specifications.yaml`, and unless lme4 1.1.35.1 is loaded. COS requires the plan to be written before anything is run.


## Rules

1. **Raw data never enters git.** `data/` contents stay gitignored. Reports show aggregates only.
2. **Variable names come from codebooks, not memory.** Every entry in `config/variables.yaml` cites the codebook it was checked against. Entries marked `verified: false` are unverified.
3. **Rebuild from source.** Start from the raw Joint EVS/WVS file and the raw country sources, never from an analytic file supplied by anyone else.
4. **No model fits before registration.** Until `registration.registered` is true in `config/specifications.yaml`, only data preparation and descriptives are allowed (N, countries, missingness, scale reliability). The run scripts enforce this.
5. **Do not tune the baseline toward Table 1.** The gap between the rebuilt baseline and the published values is reported as a result. Only genuine errors in our own code are fixed, and each fix is logged in `reports/claims.md`.
6. **The plan freezes at registration.** After the OSF registration, `config/specifications.yaml` and `R/06_fit_spec.R` change only to fix bugs. Every deviation is logged, with its reason, in `reports/deviations.md`.
7. **Failed fits stay in the results file.** A specification whose model did not converge gets `converged = FALSE`, a reason, and no estimate.
8. **N is the number the model used**, after exclusions and missing data, never the number of rows in the file.
9. **Claims ledger.** Every number intended for the outcome report goes into `reports/claims.md` with the script that produced it.

## COS materials

- [Project guidelines](https://docs.google.com/document/d/1moTEsxHb2-Z64OnkyuCXVw17oLz2vdtlvxxKiWz1_7Y/edit)
- [Robustness guidance](https://docs.google.com/document/d/1RjIzIAmEXCGIkvEmMEa9koS83FxrdS_ypo7SrfOvswI/edit)
- [Preregistration template](https://docs.google.com/document/d/1yloKFe6tlZWGZpyErpeEB2bcLXU7y3qw/edit)
- [Study sourcing sheet](https://docs.google.com/spreadsheets/d/1DFkniOWdYj6mc-j4Y52VeI_FGiPN9F452pSSAMbSI_s/edit)
- [Outcome reporting template](https://docs.google.com/document/d/1I1o98He_nPTKaU_J1A9Hc5XRiYOTGyZS/edit)
