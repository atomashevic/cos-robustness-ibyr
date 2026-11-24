source("R/06_fit_spec.R")
set.seed(2024)
nc <- 78; ni <- 300  # 23,400 rows, > 1e4
cn <- data.frame(country = factor(sprintf("K%02d", 1:nc)), democracy = runif(nc, .1, .9),
  gdp_pc_10k = rlnorm(nc, 0, .6), gov_effectiveness = rnorm(nc), pol_stability = rnorm(nc),
  control_corruption = rnorm(nc), income_group = factor(sample(letters[1:4], nc, TRUE)),
  region = factor(sample(LETTERS[1:5], nc, TRUE)), u0 = rnorm(nc, 0, .5), u1 = rnorm(nc, 0, .15))
d <- cn[rep(1:nc, each = ni), ]; n <- nrow(d)
d$att_cwc <- rnorm(n); d$att_cmean <- ave(rnorm(n), d$country)
d$sex <- factor(sample(1:2, n, TRUE)); d$age <- runif(n, 18, 85)
d$education <- factor(sample(1:3, n, TRUE)); d$marital_status <- factor(sample(1:4, n, TRUE))
d$employment <- factor(sample(1:5, n, TRUE))
d$life_satisfaction <- 6 + d$u0 + (.1 + d$u1) * d$att_cwc + .5 * d$democracy - .25 * d$att_cwc * d$democracy + rnorm(n, 0, 2)
spec <- list(d06 = "orig_full", a02 = "alt_country_mean"); fml <- spec_formula(spec)
run <- function(lab, ctrl) {
  w <- character(0); t0 <- Sys.time()
  f <- withCallingHandlers(lmer(fml, data = d, REML = FALSE, control = ctrl),
    warning = function(x) { w <<- c(w, conditionMessage(x)); invokeRestart("muffleWarning") },
    message = function(m) if (is_singular_notice(conditionMessage(m))) invokeRestart("muffleMessage"))
  cf <- convergence_failure(f, w)
  cat(sprintf("%-28s nobs=%d opt=%s feval=%s lme4conv_null=%s theta=%s b=%.5f se=%.5f CF=[%s] (%.1fs)\n", lab, nobs(f),
    f@optinfo$conv$opt, f@optinfo$feval, is.null(f@optinfo$conv$lme4), paste(signif(getME(f,"theta"),4), collapse=","),
    fixef(f)[FOCAL_TERM], sqrt(diag(as.matrix(vcov(f))))[FOCAL_TERM], paste(cf, collapse=" | "), as.numeric(Sys.time()-t0, units="secs")))
}
run("default (fit_one control)", lmerControl(optimizer = "bobyqa"))
run("default nobsmax=Inf", lmerControl(optimizer = "bobyqa", check.conv.nobsmax = Inf))
run("rhoend=0.1 default nobsmax", lmerControl(optimizer = "bobyqa", optCtrl = list(rhobeg = .5, rhoend = .1)))
run("rhoend=0.1 nobsmax=Inf", lmerControl(optimizer = "bobyqa", optCtrl = list(rhobeg = .5, rhoend = .1), check.conv.nobsmax = Inf))
# Can fit_one() pass optCtrl? Check its lmerControl call text.
cat("fit_one lmerControl call:", grep("lmerControl", deparse(fit_one), value = TRUE), "\n")
