source("/tmp/claude-1000/-home-aleksandar--claude-spares-spare-atuyRT/03675958-a2cc-40fa-8f5c-f2aad58a6c9a/scratchpad/lme4_audit/common.R")
fml <- spec_formula(spec_full)
d <- make_dat(n_i = 150, sd_u1 = 0.15, seed = 7)       # 11,700 rows (> 10000 gate)
ref <- fit_like_fit_one(fml, d)$fit
se_ref <- sqrt(diag(as.matrix(vcov(ref))))[FOCAL_TERM]
cat("ref b:", fixef(ref)[FOCAL_TERM], " se:", se_ref, " logLik:", logLik(ref), "\n")
for (k in c(1e-3, 5e-4, 3e-4, 2e-4, 1.5e-4, 1e-4)) {
  dk <- d; dk$att_cwc <- dk$att_cwc * k
  t0 <- Sys.time()
  ri <- fit_like_fit_one(fml, dk, check.conv.nobsmax = Inf)
  rd <- fit_like_fit_one(fml, dk)
  cat(sprintf("\nscale %g (%.0fs): [nobsmax=Inf] opt=%s lme4msgs=%s CF=%s\n   [default] opt=%s CF=%s | b=%.5f se=%.5f (ref se %.5f) logLik=%.2f\n",
      k, as.numeric(difftime(Sys.time(), t0, units = "secs")),
      ri$fit@optinfo$conv$opt, deparse(ri$fit@optinfo$conv$lme4$messages),
      deparse(convergence_failure(ri$fit, ri$warns)),
      rd$fit@optinfo$conv$opt, deparse(convergence_failure(rd$fit, rd$warns)),
      fixef(rd$fit)[FOCAL_TERM] * k, sqrt(diag(as.matrix(vcov(rd$fit))))[FOCAL_TERM] * k, se_ref, logLik(rd$fit)))
}
