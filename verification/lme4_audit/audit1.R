# Synthetic-only audit of lme4 2.0.6 behaviour that R/06_fit_spec.R relies on.
source("R/06_fit_spec.R")
cat("lme4", format(packageVersion("lme4")), "minqa", format(packageVersion("minqa")),
    "reformulas", format(packageVersion("reformulas")), "\n")
cat("options: doublevert =", format(getOption("lme4.doublevert.default")),
    " singtol =", format(getOption("lme4.singular.tolerance")),
    " lmerControl =", format(getOption("lmerControl")), "\n")
cat("getDoublevertDefault():", lme4::getDoublevertDefault(), " getSingTol():", lme4:::getSingTol(), "\n")

set.seed(42)
mk <- function(n_c, n_i, u1sd = 0.15) {
  g <- factor(sprintf("C%02d", rep(seq_len(n_c), each = n_i)))
  dem <- runif(n_c)[as.integer(g)]
  x <- rnorm(length(g))
  u0 <- rnorm(n_c, 0, 0.4)[as.integer(g)]; u1 <- rnorm(n_c, 0, u1sd)[as.integer(g)]
  data.frame(country = g, democracy = dem, att_cwc = x,
             age = round(runif(length(g), 18, 85)),
             life_satisfaction = 6 + u0 + (0.1 + u1) * x + 0.5 * dem - 0.25 * x * dem + rnorm(length(g), 0, 2))
}
f_small <- life_satisfaction ~ att_cwc * democracy + age + (1 + att_cwc || country)

# 1. Derivative gate. Same model, n above 1e4, with a gradient tolerance so strict it must fail.
d <- mk(78, 200)   # 15,600 rows
cat("\n== 1. derivative gate, nobs =", nrow(d), "\n")
run <- function(ctrl, label) {
  warns <- character(0)
  fit <- withCallingHandlers(lme4::lmer(f_small, data = d, REML = FALSE, control = ctrl),
    warning = function(w) { warns <<- c(warns, conditionMessage(w)); invokeRestart("muffleWarning") })
  cat(label, ": derivs NULL =", is.null(fit@optinfo$derivs),
      "| conv$opt =", fit@optinfo$conv$opt,
      "| conv$lme4 NULL =", is.null(fit@optinfo$conv$lme4),
      "| lme4 msgs =", paste(fit@optinfo$conv$lme4$messages, collapse = " / "),
      "| warnings =", paste(warns, collapse = " / "),
      "| convergence_failure() =", paste(convergence_failure(fit, warns), collapse = " / "), "\n")
  invisible(fit)
}
strict <- lme4::.makeCC("warning", tol = 1e-12, relTol = NULL)
run(lme4::lmerControl(optimizer = "bobyqa"), "A default control (as in 06)")
run(lme4::lmerControl(optimizer = "bobyqa", check.conv.grad = strict), "B strict grad tol, default nobsmax")
run(lme4::lmerControl(optimizer = "bobyqa", check.conv.grad = strict, calc.derivs = TRUE), "C strict + calc.derivs=TRUE")
run(lme4::lmerControl(optimizer = "bobyqa", check.conv.grad = strict, check.conv.nobsmax = Inf), "D strict + nobsmax=Inf")
op <- options(lmerControl = list(check.conv.nobsmax = Inf))
run(lme4::lmerControl(optimizer = "bobyqa", check.conv.grad = strict), "E strict + options(lmerControl=list(check.conv.nobsmax=Inf))")
options(op)
# Same strict check below 1e4 rows: does it fire with defaults?
d_keep <- d; d <- mk(40, 200)  # 8,000 rows
run(lme4::lmerControl(optimizer = "bobyqa", check.conv.grad = strict), "F strict, nobs 8000")
d <- d_keep

# 2. Loose bobyqa stop: optimizer code 0 but far from optimum, nobs > 1e4.
cat("\n== 2. early bobyqa stop (rhoend = 0.05), nobs =", nrow(d), "\n")
fA <- run(lme4::lmerControl(optimizer = "bobyqa", optCtrl = list(rhobeg = 0.5, rhoend = 0.05)), "loose, default checks")
fB <- run(lme4::lmerControl(optimizer = "bobyqa", optCtrl = list(rhobeg = 0.5, rhoend = 0.05), check.conv.nobsmax = Inf), "loose, nobsmax=Inf")
fR <- lme4::lmer(f_small, data = d, REML = FALSE, control = lme4::lmerControl(optimizer = "bobyqa"))
cat("deviance loose =", deviance(fA), " reference =", deviance(fR),
    " | focal loose =", fixef(fA)["att_cwc:democracy"], " ref =", fixef(fR)["att_cwc:democracy"], "\n")

# 3. maxfun failure at large n: code and warning text.
cat("\n== 3. maxfun = 5 at nobs =", nrow(d), "\n")
run(lme4::lmerControl(optimizer = "bobyqa", optCtrl = list(maxfun = 5)), "maxfun 5")

# 4. Singular fit at large n, through fit_one's handlers.
cat("\n== 4. singular fit, nobs > 1e4\n")
ds <- mk(78, 200, u1sd = 0)
ds$att_cwc <- ds$att_cwc; set.seed(3)
ds$life_satisfaction <- 6 + rnorm(78, 0, 0.4)[as.integer(ds$country)] + 0.1 * ds$att_cwc + rnorm(nrow(ds), 0, 2)
msgs <- character(0); warns <- character(0)
fs <- withCallingHandlers(lme4::lmer(f_small, data = ds, REML = FALSE, control = lme4::lmerControl(optimizer = "bobyqa")),
  message = function(m) { msgs <<- c(msgs, conditionMessage(m)); invokeRestart("muffleMessage") },
  warning = function(w) { warns <<- c(warns, conditionMessage(w)); invokeRestart("muffleWarning") })
cat("theta =", getME(fs, "theta"), "| opt$par(val) =", fs@optinfo$val, "\n")
cat("isSingular =", isSingular(fs), "| conv$lme4$messages =", deparse(fs@optinfo$conv$lme4$messages),
    "| identical to SINGULAR_MSG =", identical(fs@optinfo$conv$lme4$messages, SINGULAR_MSG), "\n")
cat("message() calls =", deparse(msgs), "| is_singular_notice =", vapply(msgs, is_singular_notice, logical(1)), "\n")
cat("warnings =", deparse(warns), "| conv$opt =", fs@optinfo$conv$opt,
    "| convergence_failure =", deparse(convergence_failure(fs, warns)), "\n")
cat("reCovs classes =", vapply(attr(fs, "reCovs"), function(o) class(o)[1], ""), "\n")

# 5. Names: fixef, vcov, ngrps, nobs with the || split term.
cat("\n== 5. naming with the full-formula shape\n")
d$sex <- factor(sample(1:2, nrow(d), TRUE)); d$education <- factor(sample(0:2, nrow(d), TRUE))
d$region <- factor(sample(c("ECA", "LAC", "SA"), 78, TRUE))[as.integer(d$country)]
d$gdp_pc_10k <- runif(78, 0.1, 8)[as.integer(d$country)]
ff <- life_satisfaction ~ att_cwc * democracy + sex + age + education + gdp_pc_10k + region + (1 + att_cwc || country)
d$life_satisfaction[sample(nrow(d), 50)] <- NA
fit <- lme4::lmer(ff, data = d, REML = FALSE, control = lme4::lmerControl(optimizer = "bobyqa"))
cat("fixef names:", names(fixef(fit)), "\n")
V <- as.matrix(vcov(fit)); cat("vcov class:", class(vcov(fit)), "| dimnames match fixef:", identical(rownames(V), names(fixef(fit))), "\n")
cat("se via 06 indexing:", sqrt(diag(V))[names(fixef(fit)) == FOCAL_TERM], " | summary SE:",
    coef(summary(fit))[FOCAL_TERM, "Std. Error"], "\n")
cat("ngrps:", deparse(ngrps(fit)), "| ngrps['country']:", unname(ngrps(fit)["country"]), "\n")
cat("nobs:", nobs(fit), "| nrow(d):", nrow(d), "| complete:", sum(complete.cases(d[, all.vars(ff)])), "\n")
cat("cnms:", deparse(fit@cnms), "\n")
cat("formula stored:", deparse(formula(fit)), "\n")
cat("ML deviance = -2 logLik:", all.equal(deviance(fit), -2 * as.numeric(logLik(fit))),
    "| REML flag:", isREML(fit), "| npar logLik df:", attr(logLik(fit), "df"), "\n")

# 6. diag_special option changes the term but what about names?
cat("\n== 6. options(lme4.doublevert.default = 'diag_special')\n")
op <- options(lme4.doublevert.default = "diag_special")
fit2 <- tryCatch(lme4::lmer(ff, data = d, REML = FALSE, control = lme4::lmerControl(optimizer = "bobyqa")), error = function(e) e)
options(op)
if (inherits(fit2, "error")) cat("error:", conditionMessage(fit2), "\n") else {
  cat("ngrps:", deparse(ngrps(fit2)), "| cnms:", deparse(fit2@cnms), "| focal equal:",
      all.equal(fixef(fit)[FOCAL_TERM], fixef(fit2)[FOCAL_TERM]), "| dev equal:", all.equal(deviance(fit), deviance(fit2)), "\n")
}
