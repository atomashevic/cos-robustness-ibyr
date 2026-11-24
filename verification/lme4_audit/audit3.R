source("R/06_fit_spec.R")
set.seed(42)
g <- factor(rep(1:78, each = 1700)); n <- length(g)
x <- rnorm(n); dem <- runif(78)[as.integer(g)]
d <- data.frame(country = g, att_cwc = x, democracy = dem, age = round(runif(n, 18, 85)),
  life_satisfaction = 6 + rnorm(78, 0, .4)[as.integer(g)] + (0.1 + rnorm(78, 0, .15)[as.integer(g)]) * x - 0.25 * x * dem + rnorm(n, 0, 2))
f <- life_satisfaction ~ att_cwc * democracy + age + (1 + att_cwc || country)
for (ctl in list(lme4::lmerControl(optimizer = "bobyqa"), lme4::lmerControl(optimizer = "bobyqa", check.conv.nobsmax = Inf))) {
  w <- character(0)
  t <- system.time(fit <- withCallingHandlers(lme4::lmer(f, data = d, REML = FALSE, control = ctl),
        warning = function(e) { w <<- c(w, conditionMessage(e)); invokeRestart("muffleWarning") }))
  cat("nobs", nobs(fit), "| nobsmax", ctl$checkConv$check.conv.nobsmax, "| derivs NULL", is.null(fit@optinfo$derivs),
      "| conv$lme4", deparse(fit@optinfo$conv$lme4), "| warns", deparse(w), "| failure", deparse(convergence_failure(fit, w)),
      "| secs", t[["elapsed"]], "\n")
}
