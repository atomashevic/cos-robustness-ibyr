suppressMessages(library(lme4))
set.seed(2)
n_g <- 30; n_i <- 40
d <- data.frame(g = factor(rep(1:n_g, each = n_i)), x = rnorm(n_g*n_i))
b0 <- rnorm(n_g, 0, 0.5); b1 <- rnorm(n_g, 0, 0.15)
d$y <- 1 + b0[d$g] + (0.3 + b1[d$g]) * d$x + rnorm(nrow(d))
fit <- function() withCallingHandlers(
  lmer(y ~ x + (1 + x || g), data = d, REML = FALSE, control = lmerControl(optimizer = "bobyqa")),
  message = function(m) { cat("  [message]", conditionMessage(m)); invokeRestart("muffleMessage") })
f <- fit(); th <- getME(f, "theta"); cat("theta:", th, "\n")
cat("unset: isSingular", isSingular(f), " msgs:", length(f@optinfo$conv$lme4$messages), "\n")
tol <- (min(th) + max(th)) / 2
options(lme4.singular.tolerance = tol)
cat("option =", tol, "\n")
cat("isSingular(f) old fit, new option:", isSingular(f), "\n")
f2 <- fit()
cat("refit msgs:", paste(f2@optinfo$conv$lme4$messages, collapse="|"), " isSingular:", isSingular(f2), "\n")
cat("opt code:", f2@optinfo$conv$opt, "\n")
