# Scratch diagnostic: why a02 and d06 barely move att_cwc:democracy.
# Run from the repository root: Rscript <this file>. Writes nothing in the repo.
source("R/06_fit_spec.R")
env <- check_environment(); specs <- read_specs(); check_registered(specs)
cat("ENV", paste(names(env), unlist(env), collapse = "; "), "\n")
options(width = 200, digits = 10)
analytic <- readRDS(file.path(paths$derived, "analytic.rds"))
imp      <- readRDS(file.path(paths$derived, "imputations.rds"))
grid     <- build_spec_grid(specs)
res      <- utils::read.csv("results/multiverse_results.csv")
country_cols <- setdiff(names(analytic), names(imp$data))
spec_of <- function(id) as.list(grid[grid$spec_id == id, ])
data_for <- function(spec, imp_i = NULL) {
  d <- if (is.null(imp_i)) analytic else cbind(mice::complete(imp, imp_i), analytic[, country_cols, drop = FALSE])
  prepare_spec_data(d, spec)
}
fit_lmer <- function(dat, spec) {
  msgs <- character(0); warns <- character(0)
  fit <- withCallingHandlers(
    lme4::lmer(spec_formula(spec), data = dat, REML = FALSE,
               control = lme4::lmerControl(optimizer = specs$settings$optimizer)),
    warning = function(w) { warns <<- c(warns, conditionMessage(w)); invokeRestart("muffleWarning") },
    message = function(m) { msgs <<- c(msgs, conditionMessage(m)); invokeRestart("muffleMessage") })
  attr(fit, "msgs") <- msgs; attr(fit, "warns") <- warns
  fit
}
coefrow <- function(fit, term) {
  b <- lme4::fixef(fit); se <- sqrt(diag(as.matrix(vcov(fit))))
  if (term %in% names(b)) sprintf("%s b=%.6f se=%.6f", term, b[term], se[term]) else sprintf("%s ABSENT", term)
}
GOV <- c("gov_effectiveness", "pol_stability", "control_corruption")
summ <- function(fit, label) {
  X <- lme4::getME(fit, "X"); b <- lme4::fixef(fit)
  cat(sprintf("\n== %s ==\n formula: %s\n", label, deparse1(formula(fit))))
  cat(sprintf(" N=%d groups=%d p(fixef)=%d rank(X)=%d ncol(model.matrix full)=%d logLik=%.4f df=%d\n",
              nobs(fit), lme4::ngrps(fit)["country"], length(b), qr(X)$rank,
              ncol(model.matrix(lme4::nobars(formula(fit)), model.frame(fit))),
              as.numeric(logLik(fit)), attr(logLik(fit), "df")))
  cat(" theta:", paste(sprintf("%s=%.6f", names(lme4::getME(fit, "theta")), lme4::getME(fit, "theta")), collapse = " "),
      " sigma=", sprintf("%.6f", sigma(fit)), " singular=", lme4::isSingular(fit), "\n")
  cat(" messages:", if (length(attr(fit, "msgs"))) paste(attr(fit, "msgs"), collapse = " | ") else "none",
      " warnings:", if (length(attr(fit, "warns"))) paste(attr(fit, "warns"), collapse = " | ") else "none", "\n")
  for (t in c(FOCAL_TERM, "democracy", "att_cwc", "att_cmean", GOV, "gdp_pc_10k")) cat("  ", coefrow(fit, t), "\n")
}
delta <- function(f0, f1, label) {
  b0 <- lme4::fixef(f0); b1 <- lme4::fixef(f1)
  cat(sprintf("  DELTA %s: focal %.3e  democracy %.3e  att_cwc %.3e  logLik %+.4f  (focal %.6f -> %.6f; democracy %.6f -> %.6f)\n",
              label, b1[FOCAL_TERM] - b0[FOCAL_TERM], b1["democracy"] - b0["democracy"],
              b1["att_cwc"] - b0["att_cwc"], as.numeric(logLik(f1) - logLik(f0)),
              b0[FOCAL_TERM], b1[FOCAL_TERM], b0["democracy"], b1["democracy"]))
}

# ---- GLS machinery for (1|country) + (0+att_cwc|country) at fixed theta ----
gls_parts <- function(X, y, g, x, theta) {
  # V_j / sigma^2 = I + t0^2 11' + t1^2 x x'; V^-1 via Woodbury, summed over countries.
  Z <- cbind(1, x); Dinv <- diag(1 / pmax(theta^2, 1e-300), 2)
  XtX <- crossprod(X); Xty <- crossprod(X, y)
  A1 <- rowsum(X, g); Ax <- rowsum(X * x, g); y1 <- rowsum(y, g); yx <- rowsum(y * x, g)
  n <- rowsum(rep(1, length(y)), g); sx <- rowsum(x, g); sxx <- rowsum(x^2, g)
  for (j in seq_len(nrow(A1))) {
    M <- solve(Dinv + matrix(c(n[j], sx[j], sx[j], sxx[j]), 2))
    XZ <- cbind(A1[j, ], Ax[j, ]); yZ <- c(y1[j], yx[j])
    XtX <- XtX - XZ %*% M %*% t(XZ); Xty <- Xty - XZ %*% M %*% yZ
  }
  list(XtVX = XtX, XtVy = Xty, beta = drop(solve(XtX, Xty)))
}
gls_cos <- function(P, a, b) P$XtVX[a, b] / sqrt(P$XtVX[a, a] * P$XtVX[b, b])

run_pair_set <- function(base_id, a02_id, d06_id, imp_i = NULL) {
  tag <- if (is.null(imp_i)) "complete-case" else sprintf("imputation %d", imp_i)
  cat(sprintf("\n################ %s / %s / %s  (%s) ################\n", base_id, a02_id, d06_id, tag))
  sb <- spec_of(base_id); sa <- spec_of(a02_id); sd <- spec_of(d06_id)
  db <- data_for(sb, imp_i); da <- data_for(sa, imp_i); dd <- data_for(sd, imp_i)
  cat(sprintf(" rows: base=%d a02=%d d06=%d; identical att_cwc base vs a02: %s; base vs d06: %s\n",
              nrow(db), nrow(da), nrow(dd), isTRUE(all.equal(db$att_cwc, da$att_cwc, tolerance = 0)),
              isTRUE(all.equal(db$att_cwc, dd$att_cwc, tolerance = 0))))
  fb <- fit_lmer(db, sb); fa <- fit_lmer(da, sa); fd <- fit_lmer(dd, sd)
  summ(fb, paste(base_id, "baseline-of-pair")); summ(fa, paste(a02_id, "a02=alt_country_mean"))
  summ(fd, paste(d06_id, "d06=alt_no_governance"))
  delta(fb, fa, "a02"); delta(fb, fd, "d06")
  if (is.null(imp_i)) for (id in c(base_id, a02_id, d06_id)) {
    r <- res[res$spec_id == id, ]; f <- list(fb, fa, fd)[[match(id, c(base_id, a02_id, d06_id))]]
    cat(sprintf("  results file %s estimate=%.10f  refit=%.10f  diff=%.2e\n", id, r$estimate,
                lme4::fixef(f)[FOCAL_TERM], lme4::fixef(f)[FOCAL_TERM] - r$estimate))
  }
  invisible(list(fb = fb, fa = fa, fd = fd, db = db, da = da, dd = dd))
}

# ---------------- 1. Complete-case pairs ----------------
cc  <- run_pair_set("IBYR_25", "IBYR_31", "IBYR_37")   # vdem2020, three items
cc2 <- run_pair_set("IBYR_28", "IBYR_34", "IBYR_40")   # vdem2020, two items
cc3 <- run_pair_set("IBYR_26", "IBYR_32", "IBYR_38")   # fieldwork, three items (democracy varies within country)
# ---------------- 2. One imputation ----------------
mi1 <- run_pair_set("IBYR_01", "IBYR_07", "IBYR_13", imp_i = 1)

# ---------------- 3. Orthogonality evidence ----------------
ortho <- function(obj, label) {
  fa <- obj$fa; da <- obj$da
  cat(sprintf("\n==== Orthogonality, %s (a02 model) ====\n", label))
  X <- lme4::getME(fa, "X"); y <- lme4::getME(fa, "y"); g <- da$country; x <- da$att_cwc
  focal <- X[, FOCAL_TERM]
  cs_att <- tapply(x, g, sum); cs_foc <- tapply(focal, g, sum)
  cat(sprintf(" max |country sum| att_cwc = %.3e ; att_cwc:democracy = %.3e ; countries with democracy varying within = %d\n",
              max(abs(cs_att)), max(abs(cs_foc)), sum(tapply(da$democracy, g, function(v) length(unique(v)) > 1))))
  lvl2 <- c("democracy", "att_cmean", "gdp_pc_10k", GOV)
  lvl2 <- lvl2[lvl2 %in% colnames(X)]
  within_const <- sapply(lvl2, function(v) max(tapply(X[, v], g, function(z) diff(range(z)))))
  cat(" max within-country range of level-2 columns:", paste(sprintf("%s=%.2e", lvl2, within_const), collapse = " "), "\n")
  cat(" OLS correlation of focal with level-2 columns:",
      paste(sprintf("%s=%.2e", lvl2, sapply(lvl2, function(v) cor(focal, X[, v]))), collapse = " "), "\n")
  th <- lme4::getME(fa, "theta"); P <- gls_parts(X, y, g, x, th)
  cat(sprintf(" GLS beta at fitted theta reproduces fixef: max|diff| = %.2e\n", max(abs(P$beta - lme4::fixef(fa)[colnames(X)]))))
  cat(" GLS (V^-1) cosine of focal with level-2 columns:",
      paste(sprintf("%s=%.2e", c("(Intercept)", lvl2), sapply(c("(Intercept)", lvl2), function(v) gls_cos(P, FOCAL_TERM, v))), collapse = " "), "\n")
  ind <- setdiff(colnames(X), c("(Intercept)", "att_cwc", FOCAL_TERM, lvl2, grep("^income_group|^region", colnames(X), value = TRUE)))
  gc <- sapply(ind, function(v) gls_cos(P, FOCAL_TERM, v))
  cat(" GLS cosine of focal with individual controls (max abs):", sprintf("%.3e (%s)", max(abs(gc)), names(gc)[which.max(abs(gc))]), "\n")
  cat(" GLS cosine of att_cmean with individual controls (max abs):",
      { gg <- sapply(ind, function(v) gls_cos(P, "att_cmean", v)); sprintf("%.3e (%s)", max(abs(gg)), names(gg)[which.max(abs(gg))]) }, "\n")
  # country-level R2 of att_cmean on the other country-level terms
  cdat <- unique(data.frame(country = g, att_cmean = da$att_cmean, X[, setdiff(colnames(X), c("(Intercept)", "att_cwc", FOCAL_TERM, ind, "att_cmean")), drop = FALSE]))
  r2 <- summary(lm(att_cmean ~ . - country, data = cdat))$r.squared
  cat(sprintf(" country-level R2 of att_cmean on the other level-2 columns: %.4f (countries=%d)\n", r2, nrow(cdat)))

  # Fixed-theta decomposition: add att_cmean holding V at the base model's theta.
  fb <- obj$fb; thb <- lme4::getME(fb, "theta")
  Xb <- X[, colnames(X) != "att_cmean"]
  Pb <- gls_parts(Xb, y, g, x, thb); Pa <- gls_parts(X, y, g, x, thb)
  cat(sprintf(" fixed-theta (base theta) focal: without att_cmean %.8f, with %.8f, delta %.3e ; lmer delta %.3e\n",
              Pb$beta[FOCAL_TERM], Pa$beta[FOCAL_TERM], Pa$beta[FOCAL_TERM] - Pb$beta[FOCAL_TERM],
              lme4::fixef(fa)[FOCAL_TERM] - lme4::fixef(fb)[FOCAL_TERM]))
  # Centre every individual-control column within country: then within block is V^-1-orthogonal to the level-2 block.
  Xc <- X; for (v in ind) Xc[, v] <- X[, v] - ave(X[, v], g)
  Pbc <- gls_parts(Xc[, colnames(Xc) != "att_cmean"], y, g, x, thb); Pac <- gls_parts(Xc, y, g, x, thb)
  cat(sprintf(" same, individual controls cluster-centred: delta %.3e\n", Pac$beta[FOCAL_TERM] - Pbc$beta[FOCAL_TERM]))
  # Same for dropping WGI (from the base model's X, which has WGI)
  if (all(GOV %in% colnames(Xb))) {
    Pd <- gls_parts(Xb[, !colnames(Xb) %in% GOV], y, g, x, thb)
    Xbc <- Xc[, colnames(Xc) != "att_cmean"]; Pdc <- gls_parts(Xbc[, !colnames(Xbc) %in% GOV], y, g, x, thb)
    cat(sprintf(" fixed-theta drop WGI: delta %.3e ; with centred controls %.3e ; lmer delta %.3e\n",
                Pd$beta[FOCAL_TERM] - Pb$beta[FOCAL_TERM], Pdc$beta[FOCAL_TERM] - Pbc$beta[FOCAL_TERM],
                lme4::fixef(obj$fd)[FOCAL_TERM] - lme4::fixef(fb)[FOCAL_TERM]))
  }
}
ortho(cc, "complete-case IBYR_25/31/37")
ortho(cc3, "complete-case fieldwork IBYR_26/32/38")
ortho(mi1, "imputation 1 IBYR_01/07/13")

# ---------------- 4. Counterfactual: uncentred moderator (diagnostic only, not a specification) ----------------
cat("\n==== Counterfactual: raw att instead of att_cwc (diagnostic, not a registered spec) ====\n")
cf <- function(dat, rhs_extra, drop_gov = FALSE) {
  rhs <- c("att * democracy", INDIVIDUAL_CONTROLS, "gdp_pc_10k", "income_group", "region")
  if (!drop_gov) rhs <- c(rhs, GOV)
  rhs <- c(rhs, rhs_extra)
  f <- as.formula(paste("life_satisfaction ~", paste(rhs, collapse = " + "), "+ (1 + att || country)"))
  suppressMessages(lme4::lmer(f, data = dat, REML = FALSE, control = lme4::lmerControl(optimizer = "bobyqa")))
}
d <- cc$db
r0 <- cf(d, NULL); r1 <- cf(d, "att_cmean"); r2 <- cf(d, NULL, drop_gov = TRUE); r3 <- cf(d, "att_cmean:democracy")
cat(sprintf(" att:democracy raw: base %.6f ; +att_cmean %.6f (delta %.3e) ; no WGI %.6f (delta %.3e) ; +att_cmean:democracy %.6f (delta %.3e)\n",
            fixef(r0)["att:democracy"], fixef(r1)["att:democracy"], fixef(r1)["att:democracy"] - fixef(r0)["att:democracy"],
            fixef(r2)["att:democracy"], fixef(r2)["att:democracy"] - fixef(r0)["att:democracy"],
            fixef(r3)["att:democracy"], fixef(r3)["att:democracy"] - fixef(r0)["att:democracy"]))
cat(" corr(att, att_cmean) =", sprintf("%.4f", cor(d$att, d$att_cmean)), "; corr(att_cwc, att_cmean) =", sprintf("%.2e", cor(d$att_cwc, d$att_cmean)), "\n")
