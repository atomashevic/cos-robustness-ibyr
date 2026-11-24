# Independent reimplementation of baseline spec IBYR_01.
# Run from the repository root:  Rscript <this file> [m_max]
# Does not call prepare_spec_data(), fit_one(), run_spec() or pool_rubin().
# Writes only to the scratchpad directory OUT.

OUT <- "/tmp/claude-1000/-home-aleksandar--claude-spares-spare-atuyRT/03675958-a2cc-40fa-8f5c-f2aad58a6c9a/scratchpad/baseline_verify"

source("R/utils.R")                       # for check_environment(), read_specs(), build_spec_grid()
env <- check_environment()                # stops if lme4 != 1.1.35.1 or lmerControl option set
print(env)
check_registered()

suppressPackageStartupMessages({
  library(lme4); library(lavaan); library(mice)
})

specs <- read_specs()
grid  <- build_spec_grid(specs)
base  <- grid[grid$is_baseline, ]
print(base)
stopifnot(base$spec_id == "IBYR_01", base$d04 == "orig_vdem2020", base$a01 == "orig_three_items",
          base$a02 == "orig_no_context", base$d06 == "orig_full", base$d02 == "orig_mi")

args  <- commandArgs(trailingOnly = TRUE)
a     <- readRDS("data/derived/analytic.rds")
imp   <- readRDS("data/derived/imputations.rds")
m     <- imp$m
m_use <- if (length(args)) as.integer(args[1]) else m
cat("m =", m, " using", m_use, "\n")

# Row alignment between mids data and analytic file (country-level columns come from analytic).
stopifnot(nrow(imp$data) == nrow(a),
          identical(as.character(imp$data$country), as.character(a$country)))
for (v in intersect(names(imp$data), names(a))) {
  ok <- identical(is.na(imp$data[[v]]), is.na(a[[v]])) &&
        isTRUE(all.equal(as.character(imp$data[[v]][!is.na(a[[v]])]), as.character(a[[v]][!is.na(a[[v]])])))
  if (!ok) stop("mids data and analytic.rds disagree on ", v)
}

items   <- c("regime_strong_leader", "regime_experts", "regime_army")
indiv   <- c("life_satisfaction", items, "sex", "age", "education", "marital_status", "employment")
country_cols <- c("dem_vdem2020", "gdp_pc_ppp", "income_group", "region",
                  "gov_effectiveness", "pol_stability", "control_corruption")
needed  <- c(indiv, country_cols, "country")

fml <- life_satisfaction ~ att_cwc * democracy + sex + age + education + marital_status + employment +
  gdp_pc_10k + income_group + region + gov_effectiveness + pol_stability + control_corruption +
  (1 + att_cwc || country)
ctrl <- lmerControl(optimizer = "bobyqa")
focal <- "att_cwc:democracy"

build_data <- function(i) {
  d <- mice::complete(imp, i)
  for (v in country_cols) d[[v]] <- a[[v]]
  d <- d[, needed]
  d <- d[stats::complete.cases(d), , drop = FALSE]
  # NO reversal here: R/02_prepare_individual.R line 40 already applies 5 - x to the three
  # items, so in analytic.rds and the mids data higher = more anti-democratic.
  # (A first run of this script reversed them a second time and got the exact sign flip;
  #  that log is kept as reimpl_run_DOUBLE_REVERSED.log.)
  cfa_fit <- lavaan::cfa("att =~ regime_strong_leader + regime_experts + regime_army", data = d)
  d$att <- as.numeric(lavaan::lavPredict(cfa_fit, method = "regression")[, "att"])
  stopifnot(all(sapply(items, function(v) cor(d$att, d[[v]]) > 0)))  # score runs with the (reversed) items
  d$att_cwc <- d$att - ave(d$att, d$country, FUN = mean)
  d$democracy  <- d$dem_vdem2020
  d$gdp_pc_10k <- d$gdp_pc_ppp / 10000
  d$income_group <- factor(d$income_group)
  d$region  <- factor(d$region)
  d$country <- droplevels(factor(d$country))
  list(d = d, cfa = cfa_fit)
}

fits <- vector("list", m_use)
per  <- vector("list", m_use)
for (i in seq_len(m_use)) {
  t0 <- Sys.time()
  bd <- build_data(i)
  d  <- bd$d
  lam <- lavaan::parameterEstimates(bd$cfa)
  lam <- lam[lam$op == "=~", "est"]
  fit <- lmer(fml, data = d, REML = FALSE, control = ctrl)
  msgs <- c(fit@optinfo$conv$lme4$messages, fit@optinfo$warnings)
  cf <- summary(fit)$coefficients
  per[[i]] <- data.frame(
    imp = i, n_rows_complete = nrow(d), n_obs = nobs(fit), n_groups = ngrps(fit)[["country"]],
    estimate = cf[focal, "Estimate"], std_error = cf[focal, "Std. Error"],
    att_cwc = cf["att_cwc", "Estimate"], democracy = cf["democracy", "Estimate"],
    loading_experts = lam[2], loading_army = lam[3],
    att_sd = sd(d$att), att_cwc_sd = sd(d$att_cwc),
    sd_int = attr(VarCorr(fit)$country, "stddev"), sd_slope = attr(VarCorr(fit)$country.1, "stddev"),
    sigma = sigma(fit), loglik = as.numeric(logLik(fit)),
    singular = isSingular(fit), opt_code = fit@optinfo$conv$opt,
    conv_messages = if (length(msgs)) paste(unlist(msgs), collapse = " | ") else "",
    secs = as.numeric(difftime(Sys.time(), t0, units = "secs"))
  )
  fits[[i]] <- fit
  if (i == 1) cat("fit size:", format(object.size(fit), units = "MB"), "\n")
  cat(sprintf("imp %2d: b = %.10f se = %.10f n = %d groups = %d conv='%s' %.1fs\n",
              i, per[[i]]$estimate, per[[i]]$std_error, per[[i]]$n_obs, per[[i]]$n_groups,
              per[[i]]$conv_messages, per[[i]]$secs))
  rm(bd, d); invisible(gc(verbose = FALSE))
}
per <- do.call(rbind, per)
write.csv(per, file.path(OUT, "reimpl_per_imputation.csv"), row.names = FALSE)

# Fixed-effect estimates and SEs for all terms, every imputation
allcf <- do.call(rbind, lapply(seq_along(fits), function(i) {
  cf <- summary(fits[[i]])$coefficients
  data.frame(imp = i, term = rownames(cf), estimate = cf[, 1], std_error = cf[, 2], row.names = NULL)
}))
write.csv(allcf, file.path(OUT, "reimpl_all_terms_per_imputation.csv"), row.names = FALSE)

if (m_use < 2) quit(save = "no")

# ---- Pool 1: mice::pool on as.mira ----
dfcom_mice <- mice:::get.dfcom(fits[[1]])
mp  <- mice::pool(mice::as.mira(fits))
smp <- summary(mp, conf.int = TRUE)
mrow <- smp[smp$term == focal, ]
prow <- mp$pooled[mp$pooled$term == focal, ]
cat("\nmice dfcom =", dfcom_mice, "\n")
print(prow, digits = 12)
print(mrow, digits = 12)

# ---- Pool 2: hand-coded Rubin's rules ----
est <- per$estimate; se <- per$std_error; mm <- length(est)
qbar <- mean(est); ubar <- mean(se^2); B <- var(est); Tv <- ubar + (1 + 1/mm) * B
lambda <- (1 + 1/mm) * B / Tv
riv    <- (1 + 1/mm) * B / ubar
df_old <- (mm - 1) * (1 + 1/riv)^2                    # Rubin (1987); equals (m-1)/lambda^2
dfcom  <- nobs(fits[[1]]) - length(fixef(fits[[1]]))  # n - k
df_obs <- (dfcom + 1) / (dfcom + 3) * dfcom * (1 - lambda)
df_br  <- 1 / (1 / df_old + 1 / df_obs)               # Barnard and Rubin (1999)
seT <- sqrt(Tv); tstat <- qbar / seT
mk <- function(df) c(p = 2 * pt(-abs(tstat), df), lo = qbar - qt(.975, df) * seT, hi = qbar + qt(.975, df) * seT)
hand <- rbind(
  barnard_rubin = c(estimate = qbar, std_error = seT, df = df_br,  mk(df_br)),
  rubin_1987    = c(estimate = qbar, std_error = seT, df = df_old, mk(df_old)),
  normal        = c(estimate = qbar, std_error = seT, df = Inf,
                    p = 2 * pnorm(-abs(tstat)), lo = qbar - qnorm(.975) * seT, hi = qbar + qnorm(.975) * seT)
)
cat(sprintf("\nqbar %.12f ubar %.12g B %.12g T %.12g lambda %.8f riv %.8f fmi-ish\n", qbar, ubar, B, Tv, lambda, riv))
cat("dfcom (n - k) =", dfcom, "\n")
print(hand, digits = 12)

pooled <- data.frame(
  method = c("mice::pool", rownames(hand)),
  estimate = c(prow$estimate, hand[, "estimate"]),
  std_error = c(sqrt(prow$t), hand[, "std_error"]),
  df = c(prow$df, hand[, "df"]),
  p_value = c(mrow$p.value, hand[, "p"]),
  ci_lower = c(mrow$`2.5 %`, hand[, "lo"]),
  ci_upper = c(mrow$`97.5 %`, hand[, "hi"]),
  dfcom = c(dfcom_mice, dfcom, dfcom, NA),
  n_obs = nobs(fits[[1]]), n_groups = ngrps(fits[[1]])[["country"]]
)
# reference numbers reported by R/07_run_baseline.R (task text, 2026-11-24)
ref <- c(estimate = -0.2579614, std_error = 0.09196927, p_value = 0.005035,
         ci_lower = -0.4382216, ci_upper = -0.07770113)
for (k in names(ref)) pooled[[paste0("diff_", k)]] <- pooled[[k]] - ref[[k]]
print(pooled, digits = 12)
write.csv(pooled, file.path(OUT, "reimpl_pooled.csv"), row.names = FALSE)
saveRDS(list(per = per, pooled = pooled, mice_pooled = mp$pooled, env = env,
             lambda = lambda, riv = riv, B = B, ubar = ubar),
        file.path(OUT, "reimpl_summary.rds"))
writeLines(capture.output(sessionInfo()), file.path(OUT, "reimpl_sessionInfo.txt"))
