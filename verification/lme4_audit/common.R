# Synthetic analytic frame with the final columns fit_one() needs. No real data.
source("R/06_fit_spec.R")
cat("lme4", as.character(packageVersion("lme4")), "| R", R.version.string, "\n")

make_dat <- function(n_c = 78, n_i = 1700, sd_u1 = 0.15, seed = 1) {
  set.seed(seed)
  cn <- data.frame(country = factor(sprintf("C%02d", seq_len(n_c))),
                   democracy = runif(n_c, 0.1, 0.9),
                   gdp_pc_10k = exp(rnorm(n_c, 9.5, 0.8)) / 1e4,
                   gov_effectiveness = rnorm(n_c), pol_stability = rnorm(n_c),
                   control_corruption = rnorm(n_c),
                   income_group = factor(sample(c("L", "LM", "UM", "H"), n_c, TRUE)),
                   region = factor(sample(c("ECA", "LAC", "SA", "EAP", "MENA"), n_c, TRUE)),
                   u0 = rnorm(n_c, 0, 0.4), u1 = rnorm(n_c, 0, sd_u1),
                   att_cmean = rnorm(n_c, 0, 0.3))
  d <- cn[rep(seq_len(n_c), each = n_i), ]
  n <- nrow(d)
  d$att_cwc <- rnorm(n)
  d$sex <- factor(sample(1:2, n, TRUE)); d$age <- round(runif(n, 18, 85))
  d$education <- factor(sample(0:2, n, TRUE)); d$marital_status <- factor(sample(1:4, n, TRUE))
  d$employment <- factor(sample(1:5, n, TRUE))
  d$life_satisfaction <- 6 + d$u0 + (0.1 + d$u1) * d$att_cwc + 0.5 * d$democracy -
    0.25 * d$att_cwc * d$democracy + 0.01 * d$age + rnorm(n, 0, 2)
  d$u0 <- d$u1 <- NULL
  rownames(d) <- NULL
  d
}

spec_full <- list(d06 = "orig_full", a02 = "alt_country_mean")
spec_min  <- list(d06 = "reduced",   a02 = "orig_none")
settings <- list(optimizer = "bobyqa")

# Verbatim copy of fit_one()'s condition handling, with extra lmerControl args.
fit_like_fit_one <- function(formula, dat, ...) {
  warns <- character(0)
  fit <- withCallingHandlers(
    tryCatch(
      lme4::lmer(formula, data = dat, REML = FALSE,
                 control = lme4::lmerControl(optimizer = "bobyqa", ...)),
      error = function(e) e
    ),
    warning = function(w) { warns <<- c(warns, conditionMessage(w)); invokeRestart("muffleWarning") },
    message = function(m) {
      if (is_singular_notice(conditionMessage(m))) invokeRestart("muffleMessage")
    }
  )
  list(fit = fit, warns = warns)
}

report <- function(label, fit, warns) {
  cat("\n====", label, "====\n")
  if (inherits(fit, "error")) { cat("ERROR:", conditionMessage(fit), "\n"); return(invisible()) }
  cat("nobs:", nobs(fit), " ngrps:", deparse(ngrps(fit)), "\n")
  cat("optinfo$conv$opt: "); dput(fit@optinfo$conv$opt)
  cat("optinfo$conv$lme4: "); dput(fit@optinfo$conv$lme4)
  cat("optinfo$derivs is NULL: ", is.null(fit@optinfo$derivs), "\n")
  cat("optinfo$feval: ", fit@optinfo$feval, " optinfo$message: "); dput(fit@optinfo$message)
  cat("optinfo$warnings: "); dput(fit@optinfo$warnings)
  cat("captured warns: "); dput(warns)
  cat("isSingular: ", isSingular(fit), "\n")
  cat("convergence_failure(): "); dput(convergence_failure(fit, warns))
}
