# Robustness Studies: Results Reporting Template

**DRAFT, 2026-11-25.** Every number below is in `reports/claims.md`, with the repository script or verification output that produced it.

## 1. Study

| | |
| --- | --- |
| Analyst | Aleksandar Tomašević (University of Belgrade, Institute of Physics Belgrade) |
| Paper ID | IBYR |
| Date completed | [ANALYST: date of submission] |
| Preregistration approved on | 2026-11-02 (registered on OSF 2026-11-09, https://osf.io/ma4g3/, registered commit `5cb7ddf`) |

## 2. Materials submitted

☒ results_IBYR.csv, as set out in the Results File Specification

☒ Your code, as run: https://github.com/atomashevic/cos-robustness-ibyr. The multiverse ran at commit `ea40556`. The results file, the script that writes it (`R/10_cos_results_file.R`), the summaries and this report are at commit `813b090`.

## 3. Execution

**Software.** R 4.6.2. lme4 1.1.35.1 for the mixed models (see below), lavaan 0.7.2 for the CFA scoring of the attitude scale, mice 3.19.0 for multiple imputation (with future 1.82.0 and furrr 0.4.0 for the parallel run), Matrix 1.7.6, haven 2.5.5, dplyr, readr, readxl, jsonlite and countrycode 1.9.0 for data preparation. The installer `R/00_packages.R` installs the pinned lme4 1.1.35.1 into a project library and the current CRAN release of any other missing package, so other package versions can differ from those listed. The models ran on the laptop environment recorded in `results/sessionInfo.txt`; the imputation ran in a separate server environment (R 4.6.2, mice 3.19.0, future 1.82.0, furrr 0.4.0).

**Data.** Joint EVS/WVS 2017 to 2021, GESIS ZA7505 v2.0.0 (doi 10.4232/1.13737), the vintage the article used, supplied by GESIS data services and checked against its codebook, errata and version variable. V-Dem Country-Year v11.1. World Bank WDI release 2022 Sep (GDP per capita, PPP, constant 2017 international dollars), WGI 2022 update, and the FY22 income classification; region from the current World Bank classification file. File names and access dates are in `docs/data_sources.md`, with sha256 hashes for every file except the WDI API download.

**The run.**

- The rebuilt analytic sample is 131,846 respondents in 78 countries, equal to the article; three-item omega is 0.631 (article .63).
- Multiple imputation (orig_mi) used m = 20, 10 iterations and the registered mice methods (predictive mean matching for numeric variables, logistic and multinomial regression for binary and nominal factors), with country indicators as predictors. A first run imputed the factors with predictive mean matching because of a bug in our code (a tibble passed to `make.method()`); it was discarded and rerun before any model used it. The final run used `mice::futuremice()` with 20 workers and seed 20261012 on a 48-thread server. futuremice() gives each worker its own random-number stream derived from the seed, so the imputations are designed to be reproducible for that seed, worker count and package versions; the run was not repeated.
- Models were fitted with lme4 1.1.35.1, the version `R/06_fit_spec.R` was written and tested against. lme4 1.1-38 and later skip the gradient and Hessian convergence checks for models with more than 10,000 observations; under 1.1.35.1 these checks ran on every fit. The run scripts stop under any other lme4 version.
- Standard errors are the model-based standard errors of `lmer` (maximum likelihood, as in Stata `mixed`). For the imputed specifications the 20 model-based standard errors are combined after fitting with Rubin's rules, with the Rubin (1987) degrees of freedom and a t test; for complete-case specifications the test is a Wald z. No robust, clustered, bootstrap or survey-design standard error was applied. The se_procedure, se_unit and se_n_units columns are left blank for all 48 rows, and the pooling is described here instead.
- effect_size (measure "other") is the standardized interaction: b x SD(within-country attitudes) x SD(democracy across countries) / SD(life satisfaction).
- Countries dropped by the model: Taiwan (1,223 respondents) in every specification, because WDI release 2022 Sep has no GDP per capita for it; Egypt and Turkey (3,615) also in the complete-case specifications, because the army-rule item is missing for every respondent in both. Imputed specifications therefore use 130,623 respondents in 77 countries; complete-case specifications use 109,495 (three items) or 112,648 (two items) respondents in 75 countries. The list per specification is in `results/multiverse_excluded_countries.csv`.
- The baseline and a sample of specifications were checked by independent reimplementations that do not use the project's fitting code. They reproduce the estimates and standard errors of 11 specifications, covering every imputed d04 x a01 cell, to within 5e-15. P values, confidence intervals and N were recomputed for all 48 rows.

**Specifications run.** 48 rows: 3 x 2 x 2 x 2 x 2, with no excluded combinations.

**Rows where status is not ok.** None. All 48 specifications converged and none was singular.

## 4. Differences from the registered preregistration

☒ None: the study ran as registered

☐ Differences, described below

The registered text names the fieldwork-year variable `S020`, which ZA7505 v2.0.0 does not contain; the fieldwork-year option uses the file's survey-year variable `year`, as the option intends (section 7). The contextual term (a02) and the governance controls (d06) ran as registered; section 7 explains why they cannot move the focal estimate.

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

I assess the focal result as robust. Across all 48 registered specifications, every model converged and every estimate of the cross-level interaction between individual anti-democratic attitudes and country-level democracy is negative (b from -0.418 to -0.238). Every 95% confidence interval excludes zero (p from .0008 to .017, with 40 of 48 below .01).

Because within-country centering makes the focal product term orthogonal to country-level main effects, adding the country mean of attitudes (a02) and dropping the governance controls (d06) cannot move the focal estimate, so the multiverse reduces to 12 distinct cells defined by the democracy index (d04), the moderator item set (a01), and missing-data handling (d02). Across those 12 cells, the standardized interaction stays between 0.93 and 1.28 times the rebuilt baseline (-0.0215 to -0.0155 against -0.0168 at baseline), and even the weakest specification (EDI 2020, three-item scale, complete cases across 75 countries) preserves the negative interaction (b = -0.238, SE = 0.100, z = -2.38, p = .017, upper 95% CI bound -0.042). Although the rebuilt baseline (b = -0.258, SE = 0.092, t = -2.80, p = .005 across 77 countries, with Taiwan excluded for missing WDI GDP) has an approximately 20 to 23% larger standard error than reported in Table 1 (b = -0.23, SE = 0.08, p = .002), neither that baseline gap nor any of the varied analytical choices overturns the sign, magnitude, or statistical significance of the published finding.

## 7. Notes and caveats

**The baseline against Table 1.** The rebuilt baseline is b = -0.258 (SE 0.092, p = .005, 95% CI -0.438 to -0.078) against the published -0.23 (0.08, p = .002, CI -0.38 to -0.09), with 130,623 respondents in 77 countries against 131,846 in 78. The sign and significance agree, but the signal is weaker than published: the rebuilt t is -2.80 against |t| of 2.94 to 3.13 implied by Table 1, and the published CI and SE together bound the published SE to 0.0750 to 0.0765, so the rebuilt SE is 20 to 23% larger. Other Table 1 terms: attitudes 0.150 (0.059) against 0.14 (0.05); democracy -0.061 (0.360) against -0.06 (0.35); random-effect SDs 0.178, 0.447 and 2.040 against 0.15, 0.44 and 2.04; empty-model ICC 0.117 against .12. Two gaps are unexplained: the intercept (6.96, SE 0.42, against 8.64, SE 1.14), whose SE no choice of reference categories reaches, so the article probably codes a continuous covariate with another origin or transform; and the likelihood-ratio test for the random attitudes slope (chi-square 158 against 215.77). The pipeline was not adjusted to close any gap.

**Taiwan.** WDI release 2022 Sep has no GDP per capita for Taiwan in any year from 2017 to 2021. The article keeps Taiwan but does not say where its GDP value came from. Under the registered rule, Taiwan is excluded from every specification.

**The army-rule item in Egypt and Turkey.** The item is missing for every respondent in Egypt (1,200, coded "not asked", as the codebook documents) and Turkey (2,415, coded -5, "missing: other", not documented in the v2.0.0 codebook or errata), and for 539 of 1,000 in Cyprus. Under multiple imputation, as registered, the item is imputed for all of Egypt and Turkey; the country indicators for these two countries cannot be estimated in the imputation model for this item and are dropped from it, so their values come from the respondents' other answers without a country-specific level. The decision to impute as registered was made after the descriptives and before any model was fitted.

**a02 and d06 cannot move the focal estimate.** Attitudes are centred within country, so the focal term att_cwc x democracy sums to zero within every country (exactly where democracy is constant within country) and is orthogonal to every country-level main effect. Adding the country mean of attitudes (a02) or dropping the three governance indicators (d06) changes the fitted models as specified, but moves the focal estimate by at most 1.1e-05 and 5.7e-05. The 48 specifications therefore carry 12 distinct results. The registered rationale for d06, that adjusting for governance quality "can absorb the country-level variation the focal term relies on", does not hold for a within-country interaction in this model.

**The scale items (a01).** Two items move the raw estimate most (median -0.401 against -0.260), but mostly because the two scores have different units: the two-item score has a smaller spread, so its coefficient is larger for the same standardized effect. On the standardized effect size, the scale items and the liberal democracy index move the focal term by similar amounts; on |t|, the liberal democracy index moves it more.

**Missing data (d02).** Complete cases against imputation mixes two changes: the method, and the country set (75 against 77 countries, because complete cases drop Egypt and Turkey). Complete cases minus imputation is +0.012 to +0.020 with three items and -0.019 to -0.012 with two. In the article, the author's complete-case check is more negative than the main estimate (-0.27 against -0.23); the three-item cells here do not reproduce that direction. The registered rationale says item missingness is below 3%, reading the article's ">3%" as a typo; pooled over the nine individual-level variables 2.88% of values are missing, but the three regime items are 6.3 to 8.9% missing each, and complete cases keep 109,495 respondents with three items and 112,648 with two, 16.2% and 13.8% fewer than the 130,623 in the imputed specifications.

**The fieldwork-year option (d04).** The registered text names the fieldwork-year variable `S020`, which the v2.0.0 file does not contain; the file's survey-year variable is `year` (codebook p. 16), and the option uses it. No respondent was interviewed in 2021, so no country-year carries the 2020 V-Dem score forward, and the list of such country-years promised in the preregistration is empty.

**Inference.** P values for the cross-level interaction are large-sample. In the 24 imputed specifications the Rubin (1987) degrees of freedom are 56,762 to 67,534 for an interaction informed by 77 countries; the 24 complete-case specifications use a Wald z with 75 countries. The Barnard-Rubin degrees of freedom used by `mice::pool` are lower (39,343 to 44,245 in the six imputed specifications refitted independently) and change p by at most 7.6e-7 (the baseline).

**What the results file does not show.** Warnings other than convergence warnings were not retained by the fitting code; fits free of any warning are documented for the independently refitted specifications only.

**The article.** On p. 2613 the article reports a second complete-case estimate labelled life satisfaction (b = -0.08, SE = 0.02) that matches the happiness model; this is probably a typographical error and does not concern the focal result.

**Source data.** The WDI archive labels the GDP series "constant 2011 international $", but its values are on the 2017 base. The region classification comes from the current World Bank file, not a 2020 to 2022 release.
