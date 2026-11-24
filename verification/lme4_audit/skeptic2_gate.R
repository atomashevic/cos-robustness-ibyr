# Skeptic 2: synthetic check of the check.conv.nobsmax gate against R/06_fit_spec.R
source("R/06_fit_spec.R")
cat("lme4", as.character(packageVersion("lme4")), "\n")
mk <- function(n_c, n_i, seed = 2) {
  set.seed(seed)
  g <- factor(rep(seq_len(n_c), each = n_i))
  x <- rnorm(n_c * n_i); z <- rep(runif(n_c), each = n_i)
  u0 <- rnorm(n_c, 0, .5)[g]; u1 <- rnorm(n_c, 0, .2)[g]
  data.frame(y = 5 + u0 + (0.1 + u1) * x - .3 * x * z + rnorm(n_c * n_i, 0, 2), x = x, z = z, g = g)
}
fitwrap <- function(dat, ctrl) {
  warns <- character(0)
  fit <- withCallingHandlers(
    lme4::lmer(y ~ x * z + (1 + x || g), data = dat, REML = FALSE, control = ctrl),
    warning = function(w) { warns <<- c(warns, conditionMessage(w)); invokeRestart("muffleWarning") },
    message = function(m) if (is_singular_notice(conditionMessage(m))) invokeRestart("muffleMessage"))
  list(fit = fit, warns = warns)
}
report <- function(lab, r) {
  f <- r$fit
  cat(sprintf("[%s] nobs=%d derivsNULL=%s conv$opt=%s conv$lme4NULL=%s dev=%.3f singular=%s\n  warns: %s\n  convergence_failure(): %s\n",
    lab, nobs(f), is.null(f@optinfo$derivs), f@optinfo$conv$opt, is.null(f@optinfo$conv$lme4),
    deviance(f), isSingular(f), paste(r$warns, collapse=" | "),
    paste(convergence_failure(f, r$warns), collapse=" | ")))
}
strict <- function(...) lme4::lmerControl(optimizer = "bobyqa", check.conv.grad = lme4::.makeCC("warning", tol = 1e-12), ...)
big <- mk(78, 200)   # 15,600 rows, above 1e4
small <- mk(40, 200) # 8,000 rows, below 1e4
report("06 default ctrl, big", fitwrap(big, lme4::lmerControl(optimizer = "bobyqa")))
report("strict grad tol, big", fitwrap(big, strict()))
report("strict grad tol, small", fitwrap(small, strict()))
report("strict, big, nobsmax=Inf", fitwrap(big, strict(check.conv.nobsmax = Inf)))
# Premature stop with ierr 0
loose <- function(...) lme4::lmerControl(optimizer = "bobyqa", optCtrl = list(rhoend = 0.05), ...)
r1 <- fitwrap(big, loose()); report("rhoend=0.05, big, default gate", r1)
r2 <- fitwrap(big, loose(check.conv.nobsmax = Inf)); report("rhoend=0.05, big, nobsmax=Inf", r2)
r3 <- fitwrap(big, lme4::lmerControl(optimizer = "bobyqa")); 
cat(sprintf("deviance gap (loose - optimum) = %.3f\n", deviance(r1$fit) - deviance(r3$fit)))
# Optimizer failure still flagged at big N
r4 <- fitwrap(big, lme4::lmerControl(optimizer = "bobyqa", optCtrl = list(maxfun = 5))); report("maxfun=5, big", r4)
