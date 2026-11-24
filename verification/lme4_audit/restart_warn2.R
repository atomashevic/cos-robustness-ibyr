source("R/06_fit_spec.R")
calls <- new.env()
# bobyqa whose first call is capped at maxfun = k (fails, code 1); later calls use bobyqa defaults.
make_opt <- function(k) { calls$n <- 0; calls$log <- character(0)
  function(fn, par, lower, upper, control) {
    calls$n <- calls$n + 1
    ctl <- control; if (calls$n == 1) ctl$maxfun <- k
    o <- minqa::bobyqa(par, fn, lower = lower, upper = upper, control = ctl)
    o$convergence <- o$ierr
    calls$log <- c(calls$log, sprintf("call%d ierr=%d par=%s", calls$n, o$ierr, paste(signif(o$par,4), collapse=",")))
    o } }
run <- function(dat, k) {
  warns <- character(0)
  fit <- withCallingHandlers(
    lme4::lmer(y ~ x + (1 + x || g), data = dat, REML = FALSE, start = list(theta = c(1, 0)),
       control = lme4::lmerControl(optimizer = make_opt(k))),
    warning = function(w) { warns <<- c(warns, conditionMessage(w)); invokeRestart("muffleWarning") },
    message = function(m) if (is_singular_notice(conditionMessage(m))) invokeRestart("muffleMessage"))
  list(fit = fit, warns = warns)
}
for (seed in 1:40) {
  set.seed(seed); ng <- 30; ni <- 40
  g <- factor(rep(1:ng, each = ni)); x <- rnorm(ng*ni)
  dat <- data.frame(y = 1 + rnorm(ng,0,.5)[g] + (0.3 + rnorm(ng,0,.15)[g]) * x + rnorm(ng*ni), x = x, g = g)
  for (k in 3:8) {
    r <- run(dat, k)
    if (calls$n >= 2 && grepl("ierr=0", calls$log[2]) && !grepl("ierr=0", calls$log[1])) {
      ref <- lme4::lmer(y ~ x + (1 + x || g), data = dat, REML = FALSE, control = lme4::lmerControl(optimizer="bobyqa"))
      cat("seed", seed, "k", k, "\n ", paste(calls$log, collapse = "\n  "), "\n")
      cat("  final conv$opt =", r$fit@optinfo$conv$opt, " lme4 msgs =", paste(r$fit@optinfo$conv$lme4$messages, collapse=";"), "\n")
      cat("  captured warnings:", paste(r$warns, collapse = " | "), "\n")
      cat("  convergence_failure():", paste(convergence_failure(r$fit, r$warns), collapse = " | "), "\n")
      cat("  convergence_failure() w/o warns:", length(convergence_failure(r$fit)), "\n")
      cat("  theta final:", lme4::getME(r$fit,"theta"), " ref bobyqa theta:", lme4::getME(ref,"theta"),
          " fixef diff:", max(abs(lme4::fixef(r$fit)-lme4::fixef(ref))), "\n")
      quit(save="no")
    }
  }
}
cat("no case found\n")
