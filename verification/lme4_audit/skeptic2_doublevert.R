suppressPackageStartupMessages(library(lme4))
cat("lme4", as.character(packageVersion("lme4")), "option at start:", deparse(getOption("lme4.doublevert.default")), "default fn:", getDoublevertDefault(), "\n")
set.seed(42)
G <- 78; n <- 150
d <- data.frame(country = factor(rep(sprintf("C%02d", 1:G), each = n)))
dem <- runif(G); d$democracy <- dem[d$country]
d$att_cwc <- rnorm(nrow(d)); d$att_cwc <- d$att_cwc - ave(d$att_cwc, d$country)
d$sex <- factor(sample(1:2, nrow(d), TRUE)); d$age <- rnorm(nrow(d), 45, 15)
u0 <- rnorm(G, 0, .5); u1 <- rnorm(G, 0, .2)
d$life_satisfaction <- 6 + u0[d$country] + (0.1 + u1[d$country] - 0.3*d$democracy) * d$att_cwc + 0.01*d$age + rnorm(nrow(d))
f <- life_satisfaction ~ att_cwc * democracy + sex + age + (1 + att_cwc || country)
ctl <- lmerControl(optimizer = "bobyqa")
fit_with <- function(opt) { op <- options(lme4.doublevert.default = opt); on.exit(options(op)); lmer(f, d, REML = FALSE, control = ctl) }
a <- lmer(f, d, REML = FALSE, control = ctl)       # option unset
s <- fit_with("split"); g <- fit_with("diag_special")
for (nm in c("unset","split","diag_special")) {
  m <- list(unset = a, split = s, diag_special = g)[[nm]]
  cat("\n==", nm, "==\n"); print(str(m@cnms)); print(ngrps(m)); cat("ngrps['country']:", unname(ngrps(m)["country"]), "\n")
  cat("focal:", fixef(m)["att_cwc:democracy"], "se:", sqrt(diag(as.matrix(vcov(m))))["att_cwc:democracy"], "dev:", deviance(m),
      "singular:", isSingular(m), "opt code:", m@optinfo$conv$opt, "msgs:", deparse(m@optinfo$conv$lme4$messages), "\n")
  print(VarCorr(m))
}
cat("\nall.equal focal split vs diag:", isTRUE(all.equal(fixef(s)["att_cwc:democracy"], fixef(g)["att_cwc:democracy"], tolerance=1e-6)), "\n")
cat("all.equal dev split vs diag:", isTRUE(all.equal(deviance(s), deviance(g), tolerance=1e-8)), " diff:", deviance(s)-deviance(g), "\n")
cat("unset identical to split cnms:", identical(a@cnms, s@cnms), "\n")
# singular case: zero slope variance
d2 <- d; d2$life_satisfaction <- 6 + u0[d$country] + (0.1 - 0.3*d$democracy) * d$att_cwc + rnorm(nrow(d))
for (opt in c("split","diag_special")) { op <- options(lme4.doublevert.default = opt)
  mm <- withCallingHandlers(lmer(f, d2, REML=FALSE, control=ctl), message=function(m){cat("  msg:", conditionMessage(m)); invokeRestart("muffleMessage")})
  options(op); cat("\nsingular case", opt, "singular:", isSingular(mm), "ngrps:", deparse(ngrps(mm)), "focal:", fixef(mm)["att_cwc:democracy"], "dev:", deviance(mm), "msgs:", deparse(mm@optinfo$conv$lme4$messages), "\n") }
