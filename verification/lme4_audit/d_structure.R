source("/tmp/claude-1000/-home-aleksandar--claude-spares-spare-atuyRT/03675958-a2cc-40fa-8f5c-f2aad58a6c9a/scratchpad/lme4_audit/common.R")
d <- make_dat(n_i = 150, sd_u1 = 0.15, seed = 6)
cat("lme4.doublevert.default option:"); dput(getOption("lme4.doublevert.default")); cat("getDoublevertDefault():", getDoublevertDefault(), "\n")
for (sp in list(spec_full, spec_min)) {
  fml <- spec_formula(sp)
  cat("\n#### formula:", deparse(fml, width.cutoff = 500), "\n")
  r <- fit_like_fit_one(fml, d)
  fit <- r$fit
  fe <- names(fixef(fit))
  cat("fixef names:"); dput(fe)
  cat("FOCAL_TERM in fixef:", FOCAL_TERM %in% fe, " count:", sum(fe == FOCAL_TERM), "\n")
  cat("theta:"); dput(getME(fit, "theta"))
  cat("length(theta)==2:", length(getME(fit, "theta")) == 2, "\n")
  vc <- VarCorr(fit); print(vc)
  cat("VarCorr names:"); dput(names(vc))
  for (nm in names(vc)) { cat(nm, "dim:", dim(vc[[nm]]), " corr attr:"); dput(attr(vc[[nm]], "correlation")) }
  cat("as.data.frame(VarCorr):\n"); print(as.data.frame(vc))
  cat("cnms:"); dput(getME(fit, "cnms")); cat("flist names:"); dput(names(getME(fit, "flist")))
  cat("ngrps(fit):"); dput(ngrps(fit)); cat("ngrps(fit)['country']:"); dput(unname(ngrps(fit)["country"]))
  se_v <- unname(sqrt(diag(as.matrix(vcov(fit))))[fe == FOCAL_TERM])
  se_s <- unname(coef(summary(fit))[FOCAL_TERM, "Std. Error"])
  cat("SE vcov:", se_v, " SE summary:", se_s, " equal:", isTRUE(all.equal(se_v, se_s)), "\n")
  cat("isSingular class dispatch:", class(isSingular(fit)), isSingular(fit), "\n")
  cat("Z columns:", ncol(getME(fit, "Z")), " (2 x 78 = 156 expected)\n")
  fo <- fit_one(d, sp, settings); cat("fit_one(): "); str(fo)
  # Compare with explicit independent specification
  alt <- lme4::lmer(update(fml, . ~ . - (1 + att_cwc || country) + (1 | country) + (0 + att_cwc | country)),
                    data = d, REML = FALSE, control = lme4::lmerControl(optimizer = "bobyqa"))
  cat("logLik || :", logLik(fit), "  explicit (1|c)+(0+x|c):", logLik(alt),
      "  focal b equal:", isTRUE(all.equal(fixef(fit)[FOCAL_TERM], fixef(alt)[FOCAL_TERM])), "\n")
  full_cov <- lme4::lmer(update(fml, . ~ . - (1 + att_cwc || country) + (1 + att_cwc | country)),
                         data = d, REML = FALSE, control = lme4::lmerControl(optimizer = "bobyqa"))
  cat("correlated (1+x|c) theta length:", length(getME(full_cov, "theta")), " logLik:", logLik(full_cov), "\n")
}
