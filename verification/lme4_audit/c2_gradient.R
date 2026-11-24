source("/tmp/claude-1000/-home-aleksandar--claude-spares-spare-atuyRT/03675958-a2cc-40fa-8f5c-f2aad58a6c9a/scratchpad/lme4_audit/common.R")
fml <- spec_formula(spec_full)
d <- make_dat(n_i = 1700, sd_u1 = 0.15, seed = 5)
ref <- fit_like_fit_one(fml, d)$fit
b_ref <- fixef(ref)[FOCAL_TERM]; se_ref <- sqrt(diag(as.matrix(vcov(ref))))[FOCAL_TERM]
cat("reference focal b:", b_ref, " se:", se_ref, " logLik:", logLik(ref), "\n")

# Case 1: random-slope variable on a poor scale (theta for the slope becomes very large).
for (k in c(1e-3, 1e-4)) {
  dk <- d; dk$att_cwc <- dk$att_cwc * k
  for (nm in c(1e4, Inf)) {
    r <- fit_like_fit_one(fml, dk, check.conv.nobsmax = nm)
    report(sprintf("c5 att_cwc x %g, nobsmax=%g", k, nm), r$fit, r$warns)
    cat("focal b (back-scaled):", fixef(r$fit)[FOCAL_TERM] * k, " ref:", b_ref,
        " | se back-scaled:", sqrt(diag(as.matrix(vcov(r$fit))))[FOCAL_TERM] * k,
        " | logLik:", logLik(r$fit), " theta:", paste(signif(getME(r$fit, "theta"), 6), collapse = ", "), "\n")
  }
}

# Case 2: bobyqa exits normally (code 0) but with a loose final trust radius.
for (nm in c(1e4, Inf)) {
  r <- fit_like_fit_one(fml, d, check.conv.nobsmax = nm, optCtrl = list(rhobeg = 0.5, rhoend = 0.1))
  report(sprintf("c6 rhoend=0.1 (early normal exit), nobsmax=%g", nm), r$fit, r$warns)
  cat("focal b:", fixef(r$fit)[FOCAL_TERM], " ref:", b_ref,
      " | se:", sqrt(diag(as.matrix(vcov(r$fit))))[FOCAL_TERM], " ref se:", se_ref,
      " | logLik:", logLik(r$fit), " theta:", paste(signif(getME(r$fit, "theta"), 6), collapse = ", "), "\n")
}
cat("reference theta:", paste(signif(getME(ref, "theta"), 6), collapse = ", "), "\n")
