# Skeptic 2: independent check of the rhoend=0.1 claim. Synthetic data only.
source("R/06_fit_spec.R")
cat("lme4", as.character(packageVersion("lme4")), "\n")
set.seed(20261124)
n_c <- 78; n_i <- 1690
cn <- data.frame(country = factor(sprintf("K%02d", 1:n_c)), democracy = runif(n_c, .1, .9),
  gdp_pc_10k = exp(rnorm(n_c, 9.4, .7))/1e4, gov_effectiveness = rnorm(n_c), pol_stability = rnorm(n_c),
  control_corruption = rnorm(n_c), income_group = factor(sample(c("L","LM","UM","H"), n_c, TRUE)),
  region = factor(sample(c("A","B","C","D","E"), n_c, TRUE)), u0 = rnorm(n_c, 0, .5), u1 = rnorm(n_c, 0, .1),
  att_cmean = rnorm(n_c, 0, .25))
d <- cn[rep(1:n_c, each = n_i), ]; n <- nrow(d)
d$att_cwc <- rnorm(n); d$sex <- factor(sample(1:2, n, TRUE)); d$age <- round(runif(n, 18, 85))
d$education <- factor(sample(0:2, n, TRUE)); d$marital_status <- factor(sample(1:4, n, TRUE))
d$employment <- factor(sample(1:5, n, TRUE))
d$life_satisfaction <- 6 + d$u0 + (.1 + d$u1)*d$att_cwc + .4*d$democracy - .2*d$att_cwc*d$democracy + rnorm(n, 0, 2)
d$u0 <- d$u1 <- NULL
spec <- list(d06 = "orig_full", a02 = "alt_country_mean")
fml <- spec_formula(spec)

# 1) fit_one() itself, default control (what 06 actually runs)
t0 <- Sys.time(); f1 <- fit_one(d, spec, list(optimizer = "bobyqa")); cat("fit_one secs:", round(as.numeric(Sys.time()-t0, units="secs")), "\n")
str(f1[c("ok","estimate","std_error","n_obs","n_groups","singular","warnings")])

# 2) Same handler as fit_one, with rhoend=0.1, default nobsmax vs Inf
run <- function(nobsmax, optCtrl) {
  warns <- character(0)
  fit <- withCallingHandlers(
    tryCatch(lme4::lmer(fml, data = d, REML = FALSE,
      control = lme4::lmerControl(optimizer = "bobyqa", check.conv.nobsmax = nobsmax, optCtrl = optCtrl)),
      error = function(e) e),
    warning = function(w) { warns <<- c(warns, conditionMessage(w)); invokeRestart("muffleWarning") },
    message = function(m) if (is_singular_notice(conditionMessage(m))) invokeRestart("muffleMessage"))
  cat("\n--- nobsmax =", nobsmax, " optCtrl =", deparse(optCtrl), "\n")
  cat("opt code:", fit@optinfo$conv$opt, " msg:", fit@optinfo$message, " feval:", fit@optinfo$feval, "\n")
  cat("conv$lme4: "); dput(fit@optinfo$conv$lme4)
  cat("warns: "); dput(warns)
  cat("convergence_failure(): "); dput(convergence_failure(fit, warns))
  cat("focal b:", fixef(fit)[FOCAL_TERM], " se:", sqrt(diag(as.matrix(vcov(fit))))[names(fixef(fit)) == FOCAL_TERM],
      " theta:", signif(getME(fit, "theta"), 5), " logLik:", as.numeric(logLik(fit)), "\n")
}
run(1e4, list(rhobeg = 0.5, rhoend = 0.1))
run(Inf, list(rhobeg = 0.5, rhoend = 0.1))
run(Inf, list())
