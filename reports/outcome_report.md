# Robustness Studies: Results Reporting Template

Every number in this report is recorded in `reports/claims.md`, with the script or verification output that produced it.

## 1. Study

| | |
| --- | --- |
| Analyst | Aleksandar Tomašević (University of Belgrade, Institute of Physics Belgrade) |
| Paper ID | IBYR |
| Date completed | 2026-11-25 (section 4 revised 2026-12-01 after COS review; no result changed) |
| Preregistration approved on | 2026-11-02 (registered on OSF 2026-11-09, https://osf.io/ma4g3/, registered commit `5cb7ddf`) |

## 2. Materials submitted

☒ `results_IBYR.csv`, as set out in the Results File Specification

☒ Code, as run: https://github.com/atomashevic/cos-robustness-ibyr. The multiverse ran at commit `ea40556`. The results file, the script that writes it (`R/10_cos_results_file.R`) and the summaries are at commit `813b090`. The source of this report is `reports/outcome_report.md`, built to PDF by `reports/latex/build_pdf.sh`.

## 3. Execution

**Software.** R 4.6.2. lme4 1.1.35.1 for the mixed models (see below), lavaan 0.7.2 for the CFA scoring of the attitude scale, mice 3.19.0 for multiple imputation (with future 1.82.0 and furrr 0.4.0 for the parallel run), Matrix 1.7.6, haven 2.5.5, dplyr, readr, readxl, jsonlite and countrycode 1.9.0 for data preparation. The installer `R/00_packages.R` installs the pinned lme4 1.1.35.1 into a project library and the current CRAN release of any other missing package, so other package versions can differ from those listed. The models ran on the laptop environment recorded in `results/sessionInfo.txt`; the imputation ran in a separate server environment (R 4.6.2, mice 3.19.0, future 1.82.0, furrr 0.4.0).

**Data.** Joint EVS/WVS 2017 to 2021, GESIS ZA7505 v2.0.0 (doi 10.4232/1.13737), the release the article used, supplied by GESIS data services and checked against its codebook, errata and version variable. V-Dem Country-Year v11.1. World Bank WDI release 2022 Sep (GDP per capita, PPP, constant 2017 international dollars), WGI 2022 update, and the FY22 income classification; region from the current World Bank classification file. File names and access dates are in `docs/data_sources.md`, with sha256 hashes for every file except the WDI API download.

**The run.**

- The rebuilt analytic sample is 131,846 respondents in 78 countries, equal to the article; three-item omega is 0.631 (article .63).
- Multiple imputation (`orig_mi`) used m = 20, 10 iterations and the registered mice methods (predictive mean matching for numeric variables, logistic and multinomial regression for binary and nominal factors), with country indicators as predictors. A first run imputed the factors with predictive mean matching because of a bug in the code (a tibble passed to `make.method()`); it was discarded and rerun before any model used it. The final run used `mice::futuremice()` with 20 workers and seed 20261012 on a 48-thread server. `futuremice()` gives each worker its own random-number stream derived from the seed, so the imputations are designed to be reproducible for that seed, worker count and package versions; the run was not repeated.
- Models were fitted with lme4 1.1.35.1, the version `R/06_fit_spec.R` was written and tested against. lme4 1.1-38 and later skip the gradient and Hessian convergence checks for models with more than 10,000 observations; under 1.1.35.1 these checks ran on every fit. The run scripts stop under any other lme4 version.
- Standard errors are the model-based standard errors of `lmer` (maximum likelihood, as in Stata `mixed`). For the imputed specifications the 20 model-based standard errors are combined after fitting with Rubin's rules, with the Rubin (1987) degrees of freedom and a t test; for complete-case specifications the test is a Wald z. No robust, clustered, bootstrap or survey-design standard error was applied. The `se_procedure`, `se_unit` and `se_n_units` columns are left blank for all 48 rows, and the pooling is described here instead.
- `effect_size` (measure "other") is the standardized interaction: b x SD(within-country attitudes) x SD(democracy across countries) / SD(life satisfaction).
- Countries dropped by the model: Taiwan (1,223 respondents) in every specification, because WDI release 2022 Sep has no GDP per capita for it, and Egypt and Turkey (3,615 respondents) in the complete-case specifications, because the army-rule item is missing for every respondent in both. Imputed specifications therefore use 130,623 respondents in 77 countries; complete-case specifications use 109,495 (three items) or 112,648 (two items) respondents in 75 countries. The list per specification is in `results/multiverse_excluded_countries.csv`.
- The baseline and a sample of specifications were checked by independent reimplementations that do not use the project's fitting code. They reproduce the estimates and standard errors of 11 specifications, covering every imputed d04 x a01 cell, to within 5e-15. P values, confidence intervals and N were recomputed for all 48 rows.

**Specifications run.** 48 rows: 3 x 2 x 2 x 2 x 2, with no excluded combinations.

**Rows where status is not ok.** None. All 48 specifications converged, with no singular fits.

## 4. Differences from the registered preregistration

☐ None: the study ran as registered

☒ Differences, described below

The table lists how the code the multiverse ran at (commit `ea40556`) differs from the code at the registered commit (`5cb7ddf`). None of the differences changes a registered dimension, option, setting or seed: `R/06_fit_spec.R` is identical at the two commits, and `config/specifications.yaml` differs only in the registration flag and the OSF link. All were in place when the multiverse ran. The imputation changes, the variable mapping and the lme4 check were made before the baseline model was fitted. The two World Bank scripts and the final version of the package installer were committed after the baseline run, at `ea40556`; the input files the two scripts build date from 2026-11-16 and were not rebuilt. Changes that only add logging, run records, output files or codebook citations (in `R/05_impute.R`, `R/07_run_baseline.R` and `config/variables.yaml`) or concern package installation (`R/00_packages.R`) are not listed in the table.

| Dimension / option | What changed | Why |
| --- | --- | --- |
| d02 Missing data, `orig_mi`: imputation methods | `R/05_impute.R` converts the data to a plain data frame before the imputation methods are chosen, so binary and nominal variables are imputed by logistic and multinomial regression. | The registered script passed a tibble to `make.method()`, which would have imputed the factors by predictive mean matching. The registered plan specifies logistic and multinomial regression, so the fix makes the code match the plan (section 3). |
| d02 Missing data, `orig_mi`: parallel run | `R/05_impute.R` runs the imputation with `mice::futuremice()` over 20 workers, with the registered seed passed as `parallelseed`. The registered script called `mice()` serially with that seed. Method, m, iterations and the imputation model are unchanged. | With the registered methods a serial run would take about 31 hours. Each worker has its own random-number stream, so the random draws differ from those of a serial run with the same seed. |
| d04 Democracy measure, `alt_vdem_fieldwork`; variable mapping | `config/variables.yaml` maps the survey year to `year` and the respondent identifier to `uniqid`, in place of `S020` and `S007`. | ZA7505 v2.0.0 contains neither `S020` nor `S007`; `year` is its survey-year variable and `uniqid` its respondent number (section 7). |
| d06 Country-level controls (both options): income group and region | `config/variables.yaml` records the source and variable for the World Bank income group (FY22 classification) and region, which were blank in the registered configuration. | The registered plan includes both controls. The registered configuration named the World Bank classifications but left the variable, the fiscal year and the source file to be recorded. |
| Country-level inputs: added scripts | `R/fetch_wdi.R` and `R/tidy_worldbank.R` were added. They download the WDI GDP series and convert the World Bank workbooks into the files that `R/03_prepare_country.R` reads. | The registered code read these files but had no script that built them. |
| All specifications: lme4 version | `R/07_run_baseline.R` and `R/08_run_multiverse.R` call a new check, `check_environment()` in `R/utils.R`, and stop unless lme4 1.1.35.1 is loaded; `R/00_packages.R` installs that version into a project library. | lme4 1.1-38 and later skip the gradient and Hessian convergence checks for models with more than 10,000 observations (section 3). |

The contextual term (a02) and the governance controls (d06) ran as registered; section 7 explains why they cannot move the focal estimate.

## 5. Prior work with this paper or these data

☒ Yes

☐ No

Yes, with the data sources in general, not with this paper or this data file.

WVS and EVS: I have analyzed earlier WVS and EVS data in unpublished work. I have not used the Joint EVS/WVS 2017 to 2021 file (ZA7505) before, and I have not analyzed the variables of this paper's model (the regime items, life satisfaction, or their relation to democracy).

V-Dem: I have used V-Dem data in earlier work unrelated to this paper.

European Social Survey: my published survey work uses the ESS. I worked on Serbia's participation in the ESS (2017 to 2025) and taught a workshop on statistical methods for ESS data (2019). Publications include Stanojević, D., & Tomašević, A. (2021). Housing and family trajectories of young adults in five countries: Sweden, Germany, United Kingdom, Italy and Serbia: Sequence analysis of European Social Survey data. Sociologija, 63(2), 262 to 288. https://doi.org/10.2298/SOC2102262S

This paper: I have not reproduced or otherwise worked with Prati (2023) before this robustness study, in the reproduction workflow or elsewhere.

## 6. Analyst's assessment

☒ Robust

☐ Mixed

☐ Not robust

I assess the focal result as robust. All 48 registered models converged, all 48 estimates of the cross-level interaction between anti-democratic attitudes and democracy are negative (b from -0.418 to -0.238), and every 95% confidence interval excludes zero (p from .0008 to .017; 40 of 48 below .01).

Within-country centering makes the focal product term orthogonal to country-level main effects, so adding the country mean of attitudes (a02) and dropping the governance controls (d06) leave the estimate unchanged. Across the 12 distinct cells formed by the democracy index (d04), the attitude items (a01), and missing-data handling (d02), the standardized interaction ranges from 0.93 to 1.28 times the rebuilt baseline (-0.0215 to -0.0155, compared with -0.0168 at baseline). In the weakest cell (EDI 2020, three items, complete cases, 75 countries), the interaction is b = -0.238 (SE = 0.100, z = -2.38, p = .017, upper 95% CI bound -0.042). The rebuilt baseline (b = -0.258, SE = 0.092, t = -2.80, p = .005 in 77 countries, excluding Taiwan for missing WDI GDP) has a 20 to 23% larger standard error than Table 1 reports (b = -0.23, SE = 0.08, p = .002), but the negative cross-level interaction holds under every varied decision.

## 7. Notes and caveats

**The baseline compared with Table 1.** The rebuilt baseline is b = -0.258 (SE 0.092, p = .005, 95% CI -0.438 to -0.078), compared with the published -0.23 (SE 0.08, p = .002, CI -0.38 to -0.09), using 130,623 respondents in 77 countries vs. 131,846 in 78. The sign and significance agree, but the signal is weaker than published: the rebuilt t is -2.80 vs. |t| of 2.94 to 3.13 implied by Table 1, and the published CI and SE together bound the published SE to 0.0750 to 0.0765, so the rebuilt SE is 20 to 23% larger. Other Table 1 terms (rebuilt vs. published): attitudes 0.150 (0.059) vs. 0.14 (0.05); democracy -0.061 (0.360) vs. -0.06 (0.35); random-effect SDs 0.178, 0.447 and 2.040 vs. 0.15, 0.44 and 2.04; empty-model ICC 0.117 vs. .12. Two gaps are unexplained: the intercept (6.96, SE 0.42, vs. 8.64, SE 1.14), where no choice of factor reference categories yields an SE that large, suggesting the article codes a continuous covariate with another origin or transform; and the likelihood-ratio test for the random attitudes slope (chi-square 158 vs. 215.77). The pipeline was not adjusted to close any gap.

**Taiwan.** WDI release 2022 Sep has no GDP per capita for Taiwan in any year from 2017 to 2021. The article keeps Taiwan but does not say where its GDP value came from. Under the registered rule, Taiwan is excluded from every specification.

**The army-rule item in Egypt and Turkey.** The item is missing for every respondent in Egypt (1,200, coded "not asked", as the codebook documents) and Turkey (2,415, coded -5, "missing: other", not documented in the v2.0.0 codebook or errata), and for 539 of 1,000 in Cyprus. Under multiple imputation, as registered, the item is imputed for all of Egypt and Turkey; the country indicators for these two countries cannot be estimated in the imputation model for this item and are dropped from it, so their values come from the respondents' other answers without a country-specific level. The decision to impute as registered was made after the descriptives and before any model was fitted.

**a02 and d06 cannot move the focal estimate.** Attitudes are centered within country, so the focal term `att_cwc` x `democracy` sums to zero within every country (exact when democracy is constant within country, and nearly exact under the fieldwork-year option) and is orthogonal to every country-level main effect. Adding the country mean of attitudes (a02) or dropping the three governance indicators (d06) changes the fitted models as specified, but moves the focal estimate by at most 1.1e-05 and 5.7e-05. The 48 specifications therefore carry 12 distinct results. The registered rationale for d06, that adjusting for governance quality "can absorb the country-level variation the focal term relies on", does not hold for a within-country interaction in this model.

**The scale items (a01).** Two items move the raw estimate most (median -0.401 vs. -0.260), but mostly because the two scores have different units: the two-item score has a smaller spread, so its coefficient is larger for the same standardized effect. On the standardized effect size, the scale items and the liberal democracy index move the focal term by similar amounts; on |t|, the liberal democracy index moves it more.

**Missing data (d02).** Comparing complete cases with multiple imputation mixes two changes: the method and the country set (75 vs. 77 countries, because complete cases drop Egypt and Turkey). The focal estimate under complete cases minus imputation is +0.012 to +0.020 with three items and -0.019 to -0.012 with two. In the article, the author's complete-case check is more negative than the main estimate (-0.27 vs. -0.23); the three-item cells here do not reproduce that direction. The registered rationale says item missingness is below 3%, reading the article's ">3%" as a typo; pooled over the nine individual-level variables 2.88% of values are missing, but the three regime items are 6.3 to 8.9% missing each, and complete cases keep 109,495 respondents with three items and 112,648 with two, 16.2% and 13.8% fewer than the 130,623 in the imputed specifications.

**The fieldwork-year option (d04).** The registered text names the fieldwork-year variable `S020`, which the v2.0.0 file does not contain; the file's survey-year variable is `year` (codebook p. 16), and the option uses it. No respondent was interviewed in 2021, so no country-year carries the 2020 V-Dem score forward, and the list of such country-years promised in the preregistration is empty.

**Inference.** P values for the cross-level interaction are large-sample. In the 24 imputed specifications the Rubin (1987) degrees of freedom are 56,762 to 67,534 for an interaction informed by 77 countries; the 24 complete-case specifications use a Wald z with 75 countries. The Barnard-Rubin degrees of freedom used by `mice::pool` are lower (39,343 to 44,245 in the six imputed specifications refitted independently) and change p by at most 7.6e-7 (the baseline).

**What the results file does not show.** Warnings other than convergence warnings were not retained by the fitting code; fits free of any warning are documented for the independently refitted specifications only.

**The article.** On p. 2613 the article reports a second complete-case estimate labeled life satisfaction (b = -0.08, SE = 0.02) that matches the happiness model; this is probably a typographical error and does not concern the focal result.

**Source data.** The WDI archive labels the GDP series "constant 2011 international $", but its values are on the 2017 base. The region classification comes from the current World Bank file, not a 2020 to 2022 release.
