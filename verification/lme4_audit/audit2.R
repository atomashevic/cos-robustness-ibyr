# Singular fits at large and small n, through fit_one-style handlers.
source("R/06_fit_spec.R")
probe <- function(dd, label) {
  msgs <- character(0); warns <- character(0)
  fs <- withCallingHandlers(lme4::lmer(y ~ x + (1 + x || g), data = dd, REML = FALSE,
                                       control = lme4::lmerControl(optimizer = "bobyqa")),
    message = function(m) { msgs <<- c(msgs, conditionMessage(m)); invokeRestart("muffleMessage") },
    warning = function(w) { warns <<- c(warns, conditionMessage(w)); invokeRestart("muffleWarning") })
  cat(label, "| nobs", nobs(fs), "| theta", signif(getME(fs, "theta"), 3),
      "| isSingular", isSingular(fs),
      "| checkConv criterion on opt par", min(fs@optinfo$val - getME(fs, "lower")) < lme4:::getSingTol(),
      "| lme4 msgs", deparse(fs@optinfo$conv$lme4$messages),
      "| identical SINGULAR_MSG", identical(fs@optinfo$conv$lme4$messages, SINGULAR_MSG),
      "| message() text", deparse(msgs), "| notice?", vapply(msgs, is_singular_notice, logical(1)),
      "| warns", deparse(warns), "| opt code", fs@optinfo$conv$opt,
      "| derivs NULL", is.null(fs@optinfo$derivs),
      "| convergence_failure", deparse(convergence_failure(fs, warns)), "\n")
}
set.seed(1)
probe(data.frame(y = rnorm(400), x = rnorm(400), g = factor(rep(1:2, each = 200))), "small n=400")
set.seed(1)
probe(data.frame(y = rnorm(20000), x = rnorm(20000), g = factor(rep(1:2, each = 10000))), "large n=20000")
set.seed(2)
gg <- factor(rep(1:78, each = 200))
probe(data.frame(y = rnorm(78, 0, .4)[as.integer(gg)] + rnorm(15600), x = rnorm(15600), g = gg), "78 groups n=15600 (slope var 0)")
cat("singular tol used by checkConv default:", lme4::lmerControl()$checkConv$check.conv.singular$tol,
    "| isSingular default tol:", eval(formals(getMethod("isSingular", "merMod"))$tol), "\n")
cat("check.conv.singular action:", lme4::lmerControl()$checkConv$check.conv.singular$action, "\n")
cat("lmerControl optimizer default:", lme4::lmerControl()$optimizer,
    "| set by 06:", lme4::lmerControl(optimizer = "bobyqa")$optimizer,
    "| autoscale:", deparse(lme4::lmerControl()$checkControl$autoscale),
    "| calc.derivs:", deparse(lme4::lmerControl()$calc.derivs),
    "| nobsmax:", lme4::lmerControl()$checkConv$check.conv.nobsmax,
    "| nparmax:", lme4::lmerControl()$checkConv$check.conv.nparmax, "\n")
