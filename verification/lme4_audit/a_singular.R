source("/tmp/claude-1000/-home-aleksandar--claude-spares-spare-atuyRT/03675958-a2cc-40fa-8f5c-f2aad58a6c9a/scratchpad/lme4_audit/common.R")

# (a1) the test file's toy singular fit, n = 400
set.seed(1)
sd0 <- data.frame(y = rnorm(400), x = rnorm(400), g = factor(rep(1:2, each = 200)))
r <- fit_like_fit_one(y ~ x + (1 + x || g), sd0)
report("a1 toy singular n=400", r$fit, r$warns)
cat("identical(msgs, SINGULAR_MSG):", identical(r$fit@optinfo$conv$lme4$messages, SINGULAR_MSG), "\n")

# (a2) full model, random slope SD = 0 in truth, n below 10000 (78 x 120 = 9360)
for (ni in c(120, 1700)) {
  d <- make_dat(n_i = ni, sd_u1 = 0, seed = 2)
  r <- fit_like_fit_one(spec_formula(spec_full), d)
  report(sprintf("a2 full model, sd_u1=0, n=%d", nrow(d)), r$fit, r$warns)
  print(VarCorr(r$fit))
  cat("identical(msgs, SINGULAR_MSG):", identical(r$fit@optinfo$conv$lme4$messages, SINGULAR_MSG), "\n")
  fo <- fit_one(d, spec_full, settings)
  cat("fit_one(): "); str(fo)
}
