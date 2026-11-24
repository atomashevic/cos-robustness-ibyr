suppressMessages(library(lme4))
cat("lme4", as.character(packageVersion("lme4")), "\n")
cat("option unset:", is.null(getOption("lme4.singular.tolerance")), " getSingTol:", lme4:::getSingTol(), "\n")
cat("lmerControl()$checkConv$check.conv.singular$tol:", lmerControl()$checkConv$check.conv.singular$tol, "\n")
set.seed(1)
# Construct a near-boundary fit: small random slope variance
n_g <- 30; n_i <- 40
d <- data.frame(g = factor(rep(1:n_g, each = n_i)), x = rnorm(n_g*n_i))
b0 <- rnorm(n_g, 0, 0.5); b1 <- rnorm(n_g, 0, 0.02)
d$y <- 1 + b0[d$g] + (0.3 + b1[d$g]) * d$x + rnorm(nrow(d))
f <- lmer(y ~ x + (1 + x || g), data = d, REML = FALSE, control = lmerControl(optimizer = "bobyqa"))
th <- getME(f, "theta"); cat("theta:", th, "\n")
cat("isSingular default:", isSingular(f), " messages:", paste(f@optinfo$conv$lme4$messages, collapse="|"), "\n")
tol_big <- max(th) * 0.9 + min(th) # choose tol above min theta
tol_big <- min(th) * 2 + 1e-8
options(lme4.singular.tolerance = tol_big)
cat("option set to", tol_big, " getSingTol:", lme4:::getSingTol(), "\n")
cat("lmerControl()$checkConv$check.conv.singular$tol:", lmerControl()$checkConv$check.conv.singular$tol, "\n")
cat("isSingular(f) with option (no refit):", isSingular(f), "\n")
f2 <- lmer(y ~ x + (1 + x || g), data = d, REML = FALSE, control = lmerControl(optimizer = "bobyqa"))
cat("refit messages:", paste(f2@optinfo$conv$lme4$messages, collapse="|"), " isSingular:", isSingular(f2), "\n")
# Does the stored control tol get frozen at lmerControl() call time?
ctl <- lmerControl(optimizer = "bobyqa"); options(lme4.singular.tolerance = NULL)
cat("ctl tol after option reset (frozen at creation):", ctl$checkConv$check.conv.singular$tol, " getSingTol now:", lme4:::getSingTol(), "\n")
