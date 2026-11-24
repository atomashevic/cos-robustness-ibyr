# skeptic 1: independent check of the nobsmax claim. Synthetic data only.
source("R/06_fit_spec.R")
cat("lme4", as.character(packageVersion("lme4")), "\n")
mk <- function(n_c, n_i, seed = 11, sd_u1 = 0.15) {
  set.seed(seed)
  cc <- data.frame(country = factor(sprintf("C%03d", seq_len(n_c))), democracy = runif(n_c, .1, .9),
                   gdp_pc_10k = exp(rnorm(n_c, 9.5, .8))/1e4,
                   income_group = factor(sample(c("L","LM","UM","H"), n_c, TRUE)),
                   region = factor(sample(c("A","B","C","D"), n_c, TRUE)),
                   u0 = rnorm(n_c, 0, .4), u1 = rnorm(n_c, 0, sd_u1))
  d <- cc[rep(seq_len(n_c), each = n_i), ]
  d$att_cwc <- rnorm(nrow(d))
  d$sex <- factor(sample(1:2, nrow(d), TRUE)); d$age <- round(runif(nrow(d), 18, 85))
  d$education <- factor(sample(0:2, nrow(d), TRUE)); d$marital_status <- factor(sample(1:4, nrow(d), TRUE))
  d$employment <- factor(sample(1:5, nrow(d), TRUE))
  d$life_satisfaction <- 6 + d$u0 + (0.1 + d$u1) * d$att_cwc + .5*d$democracy - .25*d$att_cwc*d$democracy + rnorm(nrow(d), 0, 2)
  d
}
spec <- list(d06 = "alt_no_gov", a02 = "orig_cwc")
fml <- spec_formula(spec); print(fml)
show <- function(lbl, fit, warns = character(0)) {
  cat("\n==", lbl, "== nobs", nobs(fit), "npar(theta)", length(getME(fit, "theta")),
      "| conv$opt", deparse(fit@optinfo$conv$opt), "| conv$lme4", deparse(fit@optinfo$conv$lme4),
      "| derivs NULL", is.null(fit@optinfo$derivs), "| singular", isSingular(fit), "\n")
  cat("  convergence_failure():", deparse(convergence_failure(fit, warns)), "\n")
}
cap <- function(expr) { w <- character(0)
  f <- withCallingHandlers(expr, warning = function(x) { w <<- c(w, conditionMessage(x)); invokeRestart("muffleWarning") },
                           message = function(m) invokeRestart("muffleMessage"))
  list(fit = f, warns = w) }
# 1) threshold: n just below / above 10000
for (ni in c(128, 129)) { d <- mk(78, ni); r <- cap(lmer(fml, d, REML = FALSE, control = lmerControl(optimizer = "bobyqa"))); show(sprintf("n=%d", nrow(d)), r$fit, r$warns) }
# 2) real-size, non-singular, through fit_one
d <- mk(78, 1700)
r <- cap(lmer(fml, d, REML = FALSE, control = lmerControl(optimizer = "bobyqa"))); show("n=132600 default", r$fit, r$warns)
str(fit_one(d, spec, list(optimizer = "bobyqa")))
# 3) same, tight grad tol: below 10000 it flags, above it cannot
for (ni in c(128, 1700)) { dd <- mk(78, ni)
  r <- cap(lmer(fml, dd, REML = FALSE, control = lmerControl(optimizer = "bobyqa", check.conv.grad = .makeCC("warning", tol = 1e-12))))
  show(sprintf("n=%d grad tol 1e-12", nrow(dd)), r$fit, r$warns) }
# 4) optimizer failure at n=132600: maxfun limit
r <- cap(lmer(fml, d, REML = FALSE, control = lmerControl(optimizer = "bobyqa", optCtrl = list(maxfun = 10)))); show("n=132600 maxfun=10", r$fit, r$warns)
cat("  warns:", deparse(r$warns), "\n")
# 5) singular at n=132600: messages present, filtered
ds <- mk(78, 1700, sd_u1 = 0)
r <- cap(lmer(fml, ds, REML = FALSE, control = lmerControl(optimizer = "bobyqa"))); show("n=132600 sd_u1=0", r$fit, r$warns)
