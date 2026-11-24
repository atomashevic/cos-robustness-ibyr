# Skeptic 1: check '||' expansion under default and diag_special. Synthetic data only.
source("R/06_fit_spec.R")
cat("lme4", format(packageVersion("lme4")), "| option set:", !is.null(getOption("lme4.doublevert.default")),
    "| getDoublevertDefault():", lme4::getDoublevertDefault(), "\n")
set.seed(20261124)
n_c <- 78; n_i <- 60
country <- factor(sprintf("C%02d", rep(seq_len(n_c), each = n_i)))
ci <- as.integer(country)
dem <- runif(n_c)[ci]
region <- factor(sample(c("A","B","C","D"), n_c, TRUE))[ci]
x <- rnorm(length(ci)); x <- x - ave(x, country)
dat <- data.frame(country, democracy = dem, att_cwc = x, region,
  sex = factor(sample(1:2, length(ci), TRUE)), age = round(runif(length(ci), 18, 85)))
dat$life_satisfaction <- 6 + rnorm(n_c,0,.5)[ci] + (0.1 + rnorm(n_c,0,.2)[ci]) * x + 0.4*dem - 0.3*x*dem + rnorm(length(ci),0,2)
f <- life_satisfaction ~ att_cwc * democracy + sex + age + region + (1 + att_cwc || country)
fitit <- function() lme4::lmer(f, data = dat, REML = FALSE, control = lme4::lmerControl(optimizer = "bobyqa"))
# default
options(lme4.doublevert.default = NULL)
f1 <- fitit()
options(lme4.doublevert.default = "diag_special")
cat("after set:", lme4::getDoublevertDefault(), "\n")
f2 <- fitit()
options(lme4.doublevert.default = NULL)
# explicit forms
f3 <- lme4::lmer(update(f, . ~ . - (1 + att_cwc || country) + (1 | country) + (0 + att_cwc | country)), data = dat, REML = FALSE, control = lme4::lmerControl(optimizer = "bobyqa"))
f4 <- tryCatch(lme4::lmer(update(f, . ~ . - (1 + att_cwc || country) + diag(1 + att_cwc | country)), data = dat, REML = FALSE, control = lme4::lmerControl(optimizer = "bobyqa")), error=function(e) e)
show <- function(lab, m) {
  if (inherits(m, "error")) { cat(lab, "ERROR", conditionMessage(m), "\n"); return(invisible()) }
  cat("----", lab, "\n"); cat("formula:", deparse(formula(m), width.cutoff = 500), "\n")
  cat("cnms: "); str(m@cnms)
  cat("ngrps: "); print(lme4::ngrps(m)); cat("ngrps['country']:", unname(lme4::ngrps(m)["country"]), "\n")
  cat("names(flist):", names(m@flist), "| length(theta):", length(lme4::getME(m,"theta")), "\n")
  cat(sprintf("deviance %.8f  b %.10f  se %.10f  singular %s  opt %s  msgs %s\n", deviance(m),
      lme4::fixef(m)[FOCAL_TERM], sqrt(diag(as.matrix(vcov(m))))[FOCAL_TERM], lme4::isSingular(m),
      m@optinfo$conv$opt, paste(m@optinfo$conv$lme4$messages, collapse="|")))
  print(VarCorr(m))
}
show("default ||", f1); show("diag_special ||", f2); show("explicit split", f3); show("explicit diag()", f4)
cat("all.equal deviance default vs diag_special:", isTRUE(all.equal(deviance(f1), deviance(f2))), "\n")
cat("all.equal focal b:", isTRUE(all.equal(fixef(f1)[FOCAL_TERM], fixef(f2)[FOCAL_TERM])), "\n")
cat("all.equal focal se:", isTRUE(all.equal(sqrt(diag(as.matrix(vcov(f1))))[FOCAL_TERM], sqrt(diag(as.matrix(vcov(f2))))[FOCAL_TERM])), "\n")
cat("abs diff b:", abs(fixef(f1)[FOCAL_TERM] - fixef(f2)[FOCAL_TERM]), "\n")
# Run fit_one through the repository code under both settings
spec <- list(d06 = "alt_reduced", a02 = "orig_cwc")
settings <- list(optimizer = "bobyqa")
# fit_one uses spec_formula; mimic with full variable set
dat$education <- factor(sample(1:3, nrow(dat), TRUE)); dat$marital_status <- factor(sample(1:2, nrow(dat), TRUE))
dat$employment <- factor(sample(1:2, nrow(dat), TRUE)); dat$gdp_pc_10k <- runif(n_c, 0.5, 6)[ci]
dat$income_group <- factor(sample(c("L","M","H"), n_c, TRUE))[ci]
cat("spec_formula:", deparse(spec_formula(spec), width.cutoff=500), "\n")
r1 <- fit_one(dat, spec, settings)
options(lme4.doublevert.default = "diag_special"); r2 <- fit_one(dat, spec, settings); options(lme4.doublevert.default = NULL)
str(r1[c("ok","estimate","std_error","n_obs","n_groups","singular")]); str(r2[c("ok","estimate","std_error","n_obs","n_groups","singular")])
# Singular variant: zero slope variance, check under both
dat2 <- dat; dat2$life_satisfaction <- 6 + rnorm(n_c,0,.5)[ci] + 0.1*x + 0.4*dem - 0.3*x*dem + rnorm(length(ci),0,2)
s1 <- fit_one(dat2, spec, settings)
options(lme4.doublevert.default = "diag_special"); s2 <- fit_one(dat2, spec, settings); options(lme4.doublevert.default = NULL)
str(s1[c("ok","reason","estimate","n_groups","singular")]); str(s2[c("ok","reason","estimate","n_groups","singular")])
