source("/tmp/claude-1000/-home-aleksandar--claude-spares-spare-atuyRT/03675958-a2cc-40fa-8f5c-f2aad58a6c9a/scratchpad/lme4_audit/common.R")

# bobyqa stopped by maxfun, full registered formula, n below and above 10000.
# This replicates fit_one()'s handlers (fit_one() itself cannot pass optCtrl).
for (ni in c(120, 1700)) {
  d <- make_dat(n_i = ni, sd_u1 = 0.15, seed = 3)
  for (mf in c(5, 10)) {
    r <- fit_like_fit_one(spec_formula(spec_full), d, optCtrl = list(maxfun = mf))
    report(sprintf("b full model, maxfun=%d, n=%d", mf, nrow(d)), r$fit, r$warns)
    cat("warns matching 'converge':"); dput(grep("converge", r$warns, value = TRUE, ignore.case = TRUE))
    cat("theta:"); dput(getME(r$fit, "theta"))
  }
  # reference fit without maxfun limit
  r0 <- fit_like_fit_one(spec_formula(spec_full), d)
  report(sprintf("b reference, no maxfun, n=%d", nrow(d)), r0$fit, r0$warns)
  cat("theta:"); dput(getME(r0$fit, "theta"))
}

# Opt code alone (no warnings passed) still fails?
d <- make_dat(n_i = 1700, seed = 3)
r <- fit_like_fit_one(spec_formula(spec_full), d, optCtrl = list(maxfun = 5))
cat("\nconvergence_failure(fit) without warns: "); dput(convergence_failure(r$fit))
