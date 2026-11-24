source("R/06_fit_spec.R")
sim <- function(n_c, n_i, seed = 2) {
  set.seed(seed)
  g <- factor(rep(seq_len(n_c), each = n_i)); n <- n_c * n_i
  u0 <- rnorm(n_c, 0, .4)[g]; u1 <- rnorm(n_c, 0, .15)[g]
  dem <- runif(n_c)[g]; x <- rnorm(n)
  data.frame(y = 6 + u0 + (0.1 + u1) * x + 0.5 * dem - 0.25 * x * dem + rnorm(n, 0, 2),
             x = x, dem = dem, z = rnorm(n), country = g)
}
fitw <- function(d, ctrl) {
  warns <- character(0)
  fit <- withCallingHandlers(
    lme4::lmer(y ~ x * dem + z + (1 + x || country), data = d, REML = FALSE, control = ctrl),
    warning = function(w) { warns <<- c(warns, conditionMessage(w)); invokeRestart("muffleWarning") },
    message = function(m) if (is_singular_notice(conditionMessage(m))) invokeRestart("muffleMessage"))
  list(fit = fit, warns = warns)
}
rep1 <- function(lab, r) {
  f <- r$fit
  cat(sprintf("[%s] nobs=%d singular=%s derivsNULL=%s conv$opt=%s conv$lme4NULL=%s dev=%.3f\n   warns: %s\n   convergence_failure: %s\n",
    lab, nobs(f), isSingular(f), is.null(f@optinfo$derivs), f@optinfo$conv$opt,
    is.null(f@optinfo$conv$lme4), deviance(f),
    paste(r$warns, collapse=" | "), paste(convergence_failure(f, r$warns), collapse=" | ")))
}
big <- sim(78, 200)     # 15,600 rows
small <- sim(40, 200)   # 8,000 rows
strict <- list(check.conv.grad = lme4::.makeCC("warning", tol = 1e-12, relTol = NULL))
rep1("big default", fitw(big, lmerControl(optimizer = "bobyqa")))
rep1("big strict tol", fitw(big, lmerControl(optimizer = "bobyqa", check.conv.grad = .makeCC("warning", tol = 1e-12))))
rep1("big strict nobsmax=Inf", fitw(big, lmerControl(optimizer = "bobyqa", check.conv.grad = .makeCC("warning", tol = 1e-12), check.conv.nobsmax = Inf)))
rep1("small strict default nobsmax", fitw(small, lmerControl(optimizer = "bobyqa", check.conv.grad = .makeCC("warning", tol = 1e-12))))
# forced poor optimum
rep1("big rhoend=0.05 default", fitw(big, lmerControl(optimizer = "bobyqa", optCtrl = list(rhoend = 0.05))))
rep1("big rhoend=0.05 nobsmax=Inf", fitw(big, lmerControl(optimizer = "bobyqa", optCtrl = list(rhoend = 0.05), check.conv.nobsmax = Inf)))
rep1("big maxfun=5 default", fitw(big, lmerControl(optimizer = "bobyqa", optCtrl = list(maxfun = 5))))
