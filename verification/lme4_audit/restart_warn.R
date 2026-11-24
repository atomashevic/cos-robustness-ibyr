source("R/06_fit_spec.R")
cnt <- new.env(); cnt$n <- 0; cnt$codes <- c()
trace(lme4:::optwrap, exit = quote({cnt$n <- cnt$n + 1; cnt$codes <- c(cnt$codes, lme4:::getConv(returnValue()))}), print = FALSE, where = asNamespace("lme4"))
run <- function(dat, maxfun, start = NULL) {
  cnt$n <- 0; cnt$codes <- c(); warns <- character(0)
  fit <- withCallingHandlers(
    tryCatch(lme4::lmer(y ~ x + (1 + x || g), data = dat, REML = FALSE, start = start,
        control = lme4::lmerControl(optimizer = "bobyqa", optCtrl = list(maxfun = maxfun))),
      error = function(e) e),
    warning = function(w) { warns <<- c(warns, conditionMessage(w)); invokeRestart("muffleWarning") },
    message = function(m) if (is_singular_notice(conditionMessage(m))) invokeRestart("muffleMessage"))
  if (inherits(fit, "error")) return(NULL)
  list(calls = cnt$n, codes = paste(cnt$codes, collapse=","), final_opt = fit@optinfo$conv$opt,
       theta = paste(round(lme4::getME(fit,"theta"),4), collapse=","),
       cf = paste(convergence_failure(fit, warns), collapse=" | "), warns = paste(warns, collapse=" | "))
}
found <- 0
for (seed in 1:40) {
  set.seed(seed)
  ng <- 30; ni <- 40
  g <- factor(rep(1:ng, each = ni)); x <- rnorm(ng*ni)
  u0 <- rnorm(ng, 0, 0.5)[g]; u1 <- rnorm(ng, 0, 0.08)[g]
  dat <- data.frame(y = 1 + u0 + (0.3 + u1) * x + rnorm(ng*ni), x = x, g = g)
  for (st in list(NULL, list(theta = c(1, 0)))) for (mf in 3:25) {
    r <- run(dat, mf, st)
    if (!is.null(r) && r$calls >= 2) {
      cat(sprintf("seed=%d start=%s maxfun=%d calls=%d codes=%s final_opt=%s theta=%s\n  cf=%s\n", seed,
          if (is.null(st)) "default" else "theta(1,0)", mf, r$calls, r$codes, r$final_opt, r$theta, r$cf))
      if (grepl("^[^0]", r$codes) && r$final_opt == 0) found <- found + 1
    }
  }
  if (found >= 3) break
}
cat("cases first!=0, final 0:", found, "\n")
