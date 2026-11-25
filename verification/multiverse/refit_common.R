# Independent refit helpers. Written from config/specifications.yaml and
# docs/preregistration_draft.md only; does not source R/06_fit_spec.R.
# Run from the repository root.

source("R/utils.R")
invisible(check_environment())
suppressPackageStartupMessages({
  library(lme4); library(lavaan); library(mice)
})

specs <- read_specs()
stopifnot(isTRUE(specs$registration$registered))

ana <- readRDS("data/derived/analytic.rds")

# Items in analytic.rds are already reversed (army: 1 is the modal value,
# i.e. 'very bad' after reversal). Do not reverse again.
indiv_vars <- c("sex", "age", "education", "marital_status", "employment")
country_ctrl <- function(d06) {
  base <- c("gdp10k", "income_group", "region")
  if (d06 == "orig_full") c(base, "gov_effectiveness", "pol_stability", "control_corruption") else base
}
dem_col <- function(d04) switch(d04,
  orig_vdem2020       = "dem_vdem2020",
  alt_vdem_fieldwork  = "dem_vdem_fieldwork",
  alt_vdem_libdem2020 = "dem_vdem_libdem2020")
items_for <- function(a01) if (a01 == "orig_three_items")
  c("regime_strong_leader", "regime_experts", "regime_army") else
  c("regime_strong_leader", "regime_army")

# Score the moderator. ident = "marker" (lavaan default) or "stdlv".
score_att <- function(d, a01, ident = "marker") {
  it <- items_for(a01)
  if (a01 == "orig_three_items") {
    mod <- paste("att =~", paste(it, collapse = " + "))
  } else {
    mod <- paste0("att =~ l*", it[1], " + l*", it[2])
  }
  fit <- lavaan::cfa(mod, data = d[, it], std.lv = (ident == "stdlv"), estimator = "ML")
  as.numeric(lavaan::lavPredict(fit, method = "regression")[, 1])
}

# Build model frame for one spec from a data frame with all rows.
# cc = TRUE drops rows missing any analysis variable.
build_frame <- function(d, spec, cc, ident = "marker") {
  d$gdp10k <- d$gdp_pc_ppp / 10000
  d$democracy <- d[[dem_col(spec$d04)]]
  ctrl <- country_ctrl(spec$d06)
  # Countries without a value for an included country-level control are excluded.
  d <- d[stats::complete.cases(d[, c("democracy", ctrl)]), ]
  need <- c("life_satisfaction", items_for(spec$a01), indiv_vars)
  if (cc) d <- d[stats::complete.cases(d[, need]), ]
  stopifnot(!anyNA(d[, c(need, "democracy", ctrl)]))
  d$country <- droplevels(d$country)
  d$att <- score_att(d, spec$a01, ident)
  cm <- ave(d$att, d$country)
  d$att_cwc <- d$att - cm
  d$att_cmean <- cm
  d$income_group <- factor(d$income_group); d$region <- factor(d$region)
  d
}

make_formula <- function(spec) {
  rhs <- c("att_cwc * democracy", indiv_vars, country_ctrl(spec$d06))
  if (spec$a02 == "alt_country_mean") rhs <- c(rhs, "att_cmean")
  as.formula(paste("life_satisfaction ~", paste(rhs, collapse = " + "),
                   "+ (1 + att_cwc || country)"))
}

fit_model <- function(d, spec) {
  msgs <- character(0)
  fit <- withCallingHandlers(
    lmer(make_formula(spec), data = d, REML = FALSE,
         control = lmerControl(optimizer = "bobyqa")),
    warning = function(w) { msgs <<- c(msgs, conditionMessage(w)); invokeRestart("muffleWarning") },
    message = function(m) { msgs <<- c(msgs, conditionMessage(m)); invokeRestart("muffleMessage") })
  list(fit = fit, msgs = msgs)
}

focal <- "att_cwc:democracy"

summ_cc <- function(fr, spec, id, ident) {
  f <- fit_model(fr, spec); fit <- f$fit
  b <- fixef(fit)[focal]; se <- sqrt(diag(as.matrix(vcov(fit))))[focal]
  z <- b / se
  data.frame(spec_id = id, ident = ident, estimate = unname(b), std_error = unname(se),
             statistic = unname(z), p_value = 2 * pnorm(-abs(unname(z))),
             n_obs = nobs(fit), n_groups = unname(ngrps(fit)["country"]),
             singular = isSingular(fit),
             has_cmean = "att_cmean" %in% names(fixef(fit)),
             has_wgi = "gov_effectiveness" %in% names(fixef(fit)),
             n_fixef = length(fixef(fit)),
             sd_att_cwc = sd(fr$att_cwc),
             warnings = paste(unique(f$msgs), collapse = " | "))
}
