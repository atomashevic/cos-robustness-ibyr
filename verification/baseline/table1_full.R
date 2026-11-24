# Full Table 1 check of the baseline IBYR_01. Scratch script; writes only to OUT.
# Run from the repository root: Rscript <this file>
OUT <- "/tmp/claude-1000/-home-aleksandar--claude-spares-spare-atuyRT/03675958-a2cc-40fa-8f5c-f2aad58a6c9a/scratchpad/baseline_verify/out"
stopifnot(file.exists("R/06_fit_spec.R"))
source("R/06_fit_spec.R")
specs <- read_specs()
check_registered(specs)
env <- check_environment()
cat("Environment:", paste(names(env), unlist(env), sep = " ", collapse = "; "), "\n")
suppressPackageStartupMessages(library(parallel))

analytic <- readRDS(file.path(paths$derived, "analytic.rds"))
imp      <- readRDS(file.path(paths$derived, "imputations.rds"))
grid     <- build_spec_grid(specs)
baseline <- as.list(grid[grid$is_baseline, ])
stopifnot(baseline$spec_id == "IBYR_01", baseline$d04 == "orig_vdem2020", baseline$a01 == "orig_three_items",
          baseline$a02 == "orig_no_context", baseline$d06 == "orig_full", baseline$d02 == "orig_mi")
country_cols <- setdiff(names(analytic), names(imp$data))
settings <- specs$settings

f_full <- spec_formula(baseline)
f_str  <- paste(deparse(f_full, width.cutoff = 500L), collapse = " ")
f_noslope_str <- sub("(1 + att_cwc || country)", "(1 | country)", f_str, fixed = TRUE)
stopifnot(f_noslope_str != f_str)
f_noslope <- as.formula(f_noslope_str)
f_empty   <- life_satisfaction ~ 1 + (1 | country)
f_nocov_full    <- life_satisfaction ~ att_cwc * democracy + (1 + att_cwc || country)
f_nocov_noslope <- life_satisfaction ~ att_cwc * democracy + (1 | country)
cat("Full formula:    ", f_str, "\nNo-slope formula:", f_noslope_str, "\n")

fit_ml <- function(formula, dat) {
  warns <- character(0)
  fit <- withCallingHandlers(
    tryCatch(lme4::lmer(formula, data = dat, REML = FALSE,
                        control = lme4::lmerControl(optimizer = settings$optimizer %||% "bobyqa")),
             error = function(e) e),
    warning = function(w) { warns <<- c(warns, conditionMessage(w)); invokeRestart("muffleWarning") },
    message = function(m) { if (is_singular_notice(conditionMessage(m))) invokeRestart("muffleMessage") })
  if (inherits(fit, "error")) return(list(fit = NULL, conv = paste("error:", conditionMessage(fit)), singular = NA))
  cf <- convergence_failure(fit, warns)
  list(fit = fit, conv = if (length(cf)) paste(cf, collapse = "; ") else "", singular = isTRUE(lme4::isSingular(fit)))
}

vc_sd <- function(fit) {
  v <- as.data.frame(lme4::VarCorr(fit))
  get <- function(var1) { r <- v[!is.na(v$var1) & v$var1 == var1 & v$grp != "Residual", "sdcor"]; if (length(r)) r else NA_real_ }
  c(sd_intercept = get("(Intercept)"), sd_slope = get("att_cwc"), sd_resid = v[v$grp == "Residual", "sdcor"])
}

# Closed-form ML log-likelihood of the one-way random-intercept model,
# parameters (mu, log tau, log sigma); used only for the delta-method SE of logit(ICC).
oneway_negll <- function(p, n, ybar, W) {
  mu <- p[1]; t2 <- exp(2 * p[2]); s2 <- exp(2 * p[3])
  0.5 * sum(n * log(2 * pi) + (n - 1) * log(s2) + log(s2 + n * t2) + W / s2 + n * (ybar - mu)^2 / (s2 + n * t2))
}
icc_logit_se <- function(fit, dat) {
  y <- dat$life_satisfaction; g <- dat$country
  n <- as.numeric(tapply(y, g, length)); ybar <- as.numeric(tapply(y, g, mean))
  W <- as.numeric(tapply(y, g, function(z) sum((z - mean(z))^2)))
  sds <- vc_sd(fit)
  p0 <- c(unname(lme4::fixef(fit)[1]), log(sds[["sd_intercept"]]), log(sds[["sd_resid"]]))
  ll_check <- -oneway_negll(p0, n, ybar, W) - as.numeric(logLik(fit))
  H <- stats::optimHess(p0, oneway_negll, n = n, ybar = ybar, W = W)
  V <- solve(H)
  grad <- c(0, 2, -2)  # logit(ICC) = 2 log tau - 2 log sigma
  list(logit = 2 * p0[2] - 2 * p0[3], se = sqrt(drop(t(grad) %*% V %*% grad)), ll_check = ll_check)
}

TERMS <- c("(Intercept)", "att_cwc", "democracy", "att_cwc:democracy")

one_imp <- function(i) {
  t0 <- Sys.time()
  d   <- cbind(mice::complete(imp, i), analytic[, country_cols, drop = FALSE])
  dat <- prepare_spec_data(d, baseline)
  full <- fit_ml(f_full, dat); nos <- fit_ml(f_noslope, dat); emp <- fit_ml(f_empty, dat)
  ncf  <- fit_ml(f_nocov_full, dat); ncn <- fit_ml(f_nocov_noslope, dat)
  # Secondary: empty model on all 131,846 rows of the completed data (Taiwan included).
  emp_all <- fit_ml(f_empty, d)

  fe <- lme4::fixef(full$fit); se <- sqrt(diag(as.matrix(stats::vcov(full$fit))))
  sds <- vc_sd(full$fit)
  vc_e <- vc_sd(emp$fit); icc <- vc_e[["sd_intercept"]]^2 / (vc_e[["sd_intercept"]]^2 + vc_e[["sd_resid"]]^2)
  il <- icc_logit_se(emp$fit, dat)
  vc_ea <- vc_sd(emp_all$fit); icc_all <- vc_ea[["sd_intercept"]]^2 / (vc_ea[["sd_intercept"]]^2 + vc_ea[["sd_resid"]]^2)
  il_all <- icc_logit_se(emp_all$fit, d)
  out <- data.frame(
    imputation = i,
    b_int = fe[["(Intercept)"]], se_int = se[["(Intercept)"]],
    b_att = fe[["att_cwc"]], se_att = se[["att_cwc"]],
    b_dem = fe[["democracy"]], se_dem = se[["democracy"]],
    b_inter = fe[["att_cwc:democracy"]], se_inter = se[["att_cwc:democracy"]],
    sd_slope = sds[["sd_slope"]], sd_intercept = sds[["sd_intercept"]], sd_resid = sds[["sd_resid"]],
    n_obs = stats::nobs(full$fit), n_groups = unname(lme4::ngrps(full$fit)["country"]),
    n_fixef = length(fe),
    sd_att_cwc = stats::sd(dat$att_cwc), sd_dem_country = stats::sd(tapply(dat$democracy, dat$country, mean)),
    omega = attr(dat, "omega"),
    ll_full = as.numeric(logLik(full$fit)), ll_noslope = as.numeric(logLik(nos$fit)),
    lr_chi2 = 2 * (as.numeric(logLik(full$fit)) - as.numeric(logLik(nos$fit))),
    lr_chi2_nocov = 2 * (as.numeric(logLik(ncf$fit)) - as.numeric(logLik(ncn$fit))),
    icc = icc, icc_logit = il$logit, icc_logit_se = il$se, icc_ll_check = il$ll_check,
    empty_sd_intercept = vc_e[["sd_intercept"]], empty_sd_resid = vc_e[["sd_resid"]], empty_n = stats::nobs(emp$fit),
    icc_all = icc_all, icc_all_logit = il_all$logit, icc_all_logit_se = il_all$se, empty_all_n = stats::nobs(emp_all$fit),
    empty_all_groups = unname(lme4::ngrps(emp_all$fit)["country"]),
    conv_full = full$conv, conv_noslope = nos$conv, conv_empty = emp$conv,
    conv_nocov_full = ncf$conv, conv_nocov_noslope = ncn$conv, conv_empty_all = emp_all$conv,
    sing_full = full$singular, sing_noslope = nos$singular, sing_empty = emp$singular,
    sing_nocov_full = ncf$singular, sing_nocov_noslope = ncn$singular, sing_empty_all = emp_all$singular,
    seconds = as.numeric(difftime(Sys.time(), t0, units = "secs")),
    stringsAsFactors = FALSE)
  write.csv(out, file.path(OUT, sprintf("imp_%02d.csv", i)), row.names = FALSE)
  if (i == 1L) {
    # Reference levels and fixed-effect names (no data rows).
    facs <- c("sex", "education", "marital_status", "employment", "income_group", "region")
    ref <- vapply(facs, function(v) { x <- dat[[v]]; if (is.factor(x)) levels(x)[1] else sort(unique(x))[1] }, character(1))
    writeLines(c(paste("reference", facs, ref, sep = "\t"), paste("fixef", names(fe), sep = "\t"),
                 paste("mean_age", mean(dat$age)), paste("mean_gdp_pc_10k", mean(dat$gdp_pc_10k)),
                 paste("mean_democracy_rows", mean(dat$democracy))),
               file.path(OUT, "imp01_reference_levels.txt"))
  }
  cat(sprintf("imputation %d done in %.0f s; conv full='%s' noslope='%s' empty='%s'\n", i, out$seconds,
              full$conv, nos$conv, emp$conv))
  out
}

set.seed(settings$seed)
res <- mclapply(seq_len(imp$m), function(i) tryCatch(one_imp(i), error = function(e) {
  cat("imputation", i, "ERROR:", conditionMessage(e), "\n"); NULL }), mc.cores = 3L, mc.preschedule = FALSE)
res <- do.call(rbind, res)
write.csv(res, file.path(OUT, "per_imputation.csv"), row.names = FALSE)
stopifnot(nrow(res) == imp$m)

pool_term <- function(b, s) {
  p <- pool_rubin(b, s)
  crit <- if (is.finite(p$df)) qt(0.975, p$df) else qnorm(0.975)
  stat <- p$estimate / p$std_error
  pv <- 2 * (if (is.finite(p$df)) pt(-abs(stat), p$df) else pnorm(-abs(stat)))
  c(estimate = p$estimate, std_error = p$std_error, df = p$df, p_value = pv,
    ci_lower = p$estimate - crit * p$std_error, ci_upper = p$estimate + crit * p$std_error)
}
fx <- rbind(
  intercept   = pool_term(res$b_int, res$se_int),
  att_cwc     = pool_term(res$b_att, res$se_att),
  democracy   = pool_term(res$b_dem, res$se_dem),
  interaction = pool_term(res$b_inter, res$se_inter))
# ICC CI: Rubin's rules on the logit scale, back-transformed.
pl <- pool_rubin(res$icc_logit, res$icc_logit_se)
crit <- if (is.finite(pl$df)) qt(0.975, pl$df) else qnorm(0.975)
icc_ci <- plogis(pl$estimate + c(-1, 1) * crit * pl$std_error)
pla <- pool_rubin(res$icc_all_logit, res$icc_all_logit_se)
crita <- if (is.finite(pla$df)) qt(0.975, pla$df) else qnorm(0.975)
icc_all_ci <- plogis(pla$estimate + c(-1, 1) * crita * pla$std_error)

options(digits = 10)
cat("\n== Pooled fixed effects (Rubin) ==\n"); print(fx)
summ <- function(x) c(mean = mean(x), min = min(x), max = max(x))
cat("\n== Random-effect SDs, mean over imputations ==\n")
print(rbind(sd_slope = summ(res$sd_slope), sd_intercept = summ(res$sd_intercept), sd_resid = summ(res$sd_resid)))
cat("\n== Empty-model ICC (baseline frame) ==\n"); print(summ(res$icc))
cat("ICC from pooled logit:", plogis(pl$estimate), " 95% CI (delta method, logit scale, Rubin):", icc_ci, "\n")
cat("max |closed-form loglik - lmer loglik|:", max(abs(res$icc_ll_check)), "\n")
cat("Empty model N:", unique(res$empty_n), "\n")
cat("\n== Secondary: empty-model ICC on all rows (Taiwan included) ==\n"); print(summ(res$icc_all))
cat("95% CI:", icc_all_ci, " N:", unique(res$empty_all_n), " groups:", unique(res$empty_all_groups), "\n")
cat("\n== LR test random att_cwc slope, chi2(1) ==\n"); print(summ(res$lr_chi2))
cat("p at mean chi2 (chi2(1)):", pchisq(mean(res$lr_chi2), 1, lower.tail = FALSE), "\n")
cat("Secondary, no covariates:\n"); print(summ(res$lr_chi2_nocov))
cat("\n== Sample and scale ==\n")
cat("n_obs:", unique(res$n_obs), " n_groups:", unique(res$n_groups), " n_fixef:", unique(res$n_fixef), "\n")
print(rbind(sd_att_cwc = summ(res$sd_att_cwc), sd_dem_country = summ(res$sd_dem_country), omega = summ(res$omega)))
cat("\n== Convergence (non-empty string = failure) and singular counts ==\n")
for (k in grep("^conv_", names(res), value = TRUE)) cat(k, ": failures", sum(nzchar(res[[k]])),
  if (any(nzchar(res[[k]]))) paste("|", unique(res[[k]][nzchar(res[[k]])]), collapse = " "), "\n")
for (k in grep("^sing_", names(res), value = TRUE)) cat(k, ": singular", sum(res[[k]]), "\n")

pub <- data.frame(
  term = c("Intercept", "Anti-democratic attitudes (att_cwc)", "Level of democracy", "Interaction att_cwc:democracy",
           "SD of attitudes slope", "SD of random intercept", "SD of level-1 residual",
           "Empty-model ICC", "LR chi2(1) random slope", "N respondents", "N countries"),
  published_b = c(8.64, 0.14, -0.06, -0.23, 0.15, 0.44, 2.04, 0.12, 215.77, 131846, 78),
  published_se = c(1.14, 0.05, 0.35, 0.08, 0.02, 0.04, 0.00, NA, NA, NA, NA),
  published_ci_lower = c(6.40, 0.04, -0.75, -0.38, 0.12, 0.37, 2.03, 0.09, NA, NA, NA),
  published_ci_upper = c(10.87, 0.23, 0.62, -0.09, 0.18, 0.51, 2.05, 0.15, NA, NA, NA),
  rebuilt_b = c(fx[, "estimate"], mean(res$sd_slope), mean(res$sd_intercept), mean(res$sd_resid),
                mean(res$icc), mean(res$lr_chi2), unique(res$n_obs), unique(res$n_groups)),
  rebuilt_se = c(fx[, "std_error"], rep(NA, 7)),
  rebuilt_p = c(fx[, "p_value"], rep(NA, 4), pchisq(mean(res$lr_chi2), 1, lower.tail = FALSE), NA, NA),
  rebuilt_ci_lower = c(fx[, "ci_lower"], rep(NA, 3), icc_ci[1], NA, NA, NA),
  rebuilt_ci_upper = c(fx[, "ci_upper"], rep(NA, 3), icc_ci[2], NA, NA, NA))
pub$difference <- pub$rebuilt_b - pub$published_b
write.csv(pub, file.path(OUT, "table1_published_vs_rebuilt.csv"), row.names = FALSE)
cat("\n== Table 1 published vs rebuilt ==\n"); print(pub, row.names = FALSE)
