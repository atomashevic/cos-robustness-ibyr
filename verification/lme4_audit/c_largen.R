source("/tmp/claude-1000/-home-aleksandar--claude-spares-spare-atuyRT/03675958-a2cc-40fa-8f5c-f2aad58a6c9a/scratchpad/lme4_audit/common.R")

d <- make_dat(n_i = 1700, seed = 4)                 # 78 x 1700 = 132,600 rows
# Poor scaling: gdp in raw dollars-squared scale, age in seconds.
bad <- d
bad$gdp_pc_10k <- bad$gdp_pc_10k * 1e7
bad$age <- bad$age * 3.15e7
# Near-collinearity among country controls.
bad$control_corruption <- bad$gov_effectiveness + rnorm(nrow(cn <- unique(bad[c("country")])), 0, 1e-4)[as.integer(bad$country)]
fml <- spec_formula(spec_full)

r_ok   <- fit_like_fit_one(fml, d)
report("c0 well-scaled, default checks, n=132600", r_ok$fit, r_ok$warns)

r_def  <- fit_like_fit_one(fml, bad)
report("c1 badly scaled + collinear, DEFAULT control (as fit_one), n=132600", r_def$fit, r_def$warns)
cat("check.scaleX warning matches 'converge':",
    length(grep("converge", r_def$warns, ignore.case = TRUE)) > 0, "\n")
fo <- fit_one(bad, spec_full, settings)
cat("fit_one() on badly scaled data: "); str(fo)

r_inf  <- fit_like_fit_one(fml, bad, check.conv.nobsmax = Inf)
report("c2 same data, check.conv.nobsmax=Inf (1.1.35.1-like proxy)", r_inf$fit, r_inf$warns)

r_tiny <- fit_like_fit_one(fml, bad, check.conv.nobsmax = Inf,
                           check.conv.grad = lme4::.makeCC("warning", tol = 1e-12, relTol = NULL))
report("c3 same data, nobsmax=Inf and grad tol=1e-12 (forced)", r_tiny$fit, r_tiny$warns)

r_tiny_def <- fit_like_fit_one(fml, bad,
                               check.conv.grad = lme4::.makeCC("warning", tol = 1e-12, relTol = NULL))
report("c4 grad tol=1e-12 but default nobsmax (checks skipped?)", r_tiny_def$fit, r_tiny_def$warns)

# Does the poor scaling change the focal estimate? Compare to well-scaled refit of the same 'bad' data.
good_bad <- bad; good_bad$gdp_pc_10k <- good_bad$gdp_pc_10k / 1e7; good_bad$age <- good_bad$age / 3.15e7
r_gb <- fit_like_fit_one(fml, good_bad)
cat("\nfocal b, badly scaled:", fixef(r_def$fit)[FOCAL_TERM], " rescaled:", fixef(r_gb$fit)[FOCAL_TERM],
    "\nfocal SE badly scaled:", sqrt(diag(as.matrix(vcov(r_def$fit))))[FOCAL_TERM],
    " rescaled:", sqrt(diag(as.matrix(vcov(r_gb$fit))))[FOCAL_TERM],
    "\nlogLik badly scaled:", logLik(r_def$fit), " rescaled:", logLik(r_gb$fit), "\n")
cat("theta bad:"); dput(getME(r_def$fit, "theta")); cat("theta rescaled:"); dput(getME(r_gb$fit, "theta"))
