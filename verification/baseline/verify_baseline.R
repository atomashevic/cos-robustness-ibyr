# Per-imputation verification of the baseline IBYR_01 with the project's own functions.
# Run from the repository root: Rscript <this file>. Writes only to the scratch dir.
out_dir <- "/tmp/claude-1000/-home-aleksandar--claude-spares-spare-atuyRT/03675958-a2cc-40fa-8f5c-f2aad58a6c9a/scratchpad/baseline_verify"

source("R/06_fit_spec.R")
env <- check_environment()   # stops if lme4 is not 1.1.35.1 or lmerControl option set
cat("Environment:", paste(names(env), unlist(env), sep = " ", collapse = "; "), "\n")
cat("lme4 namespace path:", find.package("lme4"), "\n")
cat("check_registered:", isTRUE(check_registered(read_specs())), "\n")

specs    <- read_specs()
analytic <- readRDS(file.path(paths$derived, "analytic.rds"))
imp      <- readRDS(file.path(paths$derived, "imputations.rds"))
grid     <- build_spec_grid(specs)
baseline <- as.list(grid[grid$is_baseline, ])
cat("Baseline row:\n"); print(as.data.frame(baseline))
cat("n baseline rows:", sum(grid$is_baseline), "\n")
cat("Formula:", deparse(spec_formula(baseline), width.cutoff = 500), "\n")
cat("rows analytic:", nrow(analytic), " rows imp$data:", nrow(imp$data), " m:", imp$m, "\n")
cat("country identical (analytic vs imp$data):", identical(as.character(analytic$country), as.character(imp$data$country)), "\n")
country_cols <- setdiff(names(analytic), names(imp$data))
cat("country_cols:", paste(country_cols, collapse = ", "), "\n")

set.seed(specs$settings$seed)
settings <- specs$settings
rows <- list(); frames_countries <- list()
for (i in seq_len(imp$m)) {
  t0 <- Sys.time()
  d   <- cbind(mice::complete(imp, i), analytic[, country_cols, drop = FALSE])
  dat <- prepare_spec_data(d, baseline)
  frames_countries[[i]] <- levels(dat$country)
  f <- fit_one(dat, baseline, settings)

  # Refit with the identical call to inspect optinfo (fit_one does not return the fit).
  warns <- character(0); msgs <- character(0)
  fit <- withCallingHandlers(
    lme4::lmer(spec_formula(baseline), data = dat, REML = FALSE,
               control = lme4::lmerControl(optimizer = settings$optimizer %||% "bobyqa")),
    warning = function(w) { warns <<- c(warns, conditionMessage(w)); invokeRestart("muffleWarning") },
    message = function(m) { msgs <<- c(msgs, trimws(conditionMessage(m))); invokeRestart("muffleMessage") }
  )
  oi <- fit@optinfo
  derivs <- oi$derivs
  max_abs_grad <- if (!is.null(derivs)) max(abs(derivs$gradient)) else NA
  sc_grad <- if (!is.null(derivs)) tryCatch(max(abs(solve(chol(derivs$Hessian), derivs$gradient))), error = function(e) NA) else NA
  hess_eig_min <- if (!is.null(derivs)) min(eigen(derivs$Hessian, only.values = TRUE)$values) else NA
  b_refit <- unname(lme4::fixef(fit)[FOCAL_TERM])
  th <- lme4::getME(fit, "theta")
  lme4_msgs <- as.character(unlist(oi$conv$lme4$messages))
  rows[[i]] <- data.frame(
    imputation = i,
    ok = f$ok,
    reason = if (is.null(f$reason)) NA_character_ else f$reason,
    estimate = if (f$ok) f$estimate else NA_real_,
    std_error = if (f$ok) f$std_error else NA_real_,
    effect_size = if (f$ok) f$effect_size else NA_real_,
    singular = if (f$ok) f$singular else NA,
    warnings = if (f$ok) paste(f$warnings, collapse = " | ") else NA_character_,
    n_warnings = if (f$ok) length(f$warnings) else NA_integer_,
    n_obs = if (f$ok) f$n_obs else NA_integer_,
    n_groups = if (f$ok) f$n_groups else NA_integer_,
    nrow_frame = nrow(dat),
    omega = attr(dat, "omega"),
    opt_code = oi$conv$opt,
    optimizer = oi$optimizer,
    feval = oi$feval,
    lme4_messages = paste(lme4_msgs, collapse = " | "),
    lme4_conv_code = paste(unlist(oi$conv$lme4$code), collapse = " | "),
    refit_warnings = paste(warns, collapse = " | "),
    refit_messages = paste(msgs, collapse = " | "),
    derivs_present = !is.null(derivs),
    max_abs_gradient = max_abs_grad,
    max_abs_scaled_gradient = sc_grad,
    min_hessian_eigen = hess_eig_min,
    theta_intercept = unname(th[1]), theta_slope = unname(th[2]),
    isSingular_refit = lme4::isSingular(fit),
    refit_matches_fit_one = isTRUE(f$ok) && identical(b_refit, f$estimate),
    stringsAsFactors = FALSE
  )
  cat(sprintf("imp %2d: ok=%s b=%.10f se=%.10f n=%d g=%d sing=%s opt=%s derivs=%s maxgrad=%.3g scgrad=%.3g msgs='%s' warns='%s' (%.1fs)\n",
              i, f$ok, f$estimate, f$std_error, f$n_obs, f$n_groups, f$singular, oi$conv$opt,
              !is.null(derivs), max_abs_grad, sc_grad, rows[[i]]$lme4_messages, rows[[i]]$refit_warnings,
              as.numeric(difftime(Sys.time(), t0, units = "secs"))))
}
tab <- do.call(rbind, rows)
write.csv(tab, file.path(out_dir, "baseline_per_imputation.csv"), row.names = FALSE)

cat("\nAll ok:", all(tab$ok), " any singular:", any(tab$singular), " any fit_one warnings:", any(tab$n_warnings > 0),
    " any lme4 msgs:", any(nzchar(tab$lme4_messages)), " all derivs present:", all(tab$derivs_present),
    " all opt code 0:", all(tab$opt_code == 0), " refit identical:", all(tab$refit_matches_fit_one), "\n")
cat("n_obs range:", range(tab$n_obs), " n_groups range:", range(tab$n_groups), " omega range:", sprintf("%.6f", range(tab$omega)), "\n")
cat("estimate range:", sprintf("%.7f", range(tab$estimate)), " se range:", sprintf("%.7f", range(tab$std_error)), "\n")

# Countries
same_frames <- all(vapply(frames_countries, identical, logical(1), frames_countries[[1]]))
cat("\nCountry set identical across imputations:", same_frames, "\n")
all_c <- levels(droplevels(analytic$country))
in_frame <- frames_countries[[1]]
cat("Countries in analytic:", length(all_c), " in model frame:", length(in_frame), "\n")
cat("Model frame countries:", paste(in_frame, collapse = " "), "\n")
missing_c <- setdiff(all_c, in_frame)
cat("Missing from model frame:", paste(missing_c, collapse = " "), "\n")
for (mc in missing_c) {
  sub <- analytic[analytic$country == mc, ]
  cat(sprintf("  %s: rows %d; NA share in country-level needed vars: %s\n", mc, nrow(sub),
              paste(sprintf("%s=%.3f", c("dem_vdem2020", "gdp_pc_ppp", "income_group", "region", GOVERNANCE),
                            sapply(c("dem_vdem2020", "gdp_pc_ppp", "income_group", "region", GOVERNANCE), function(v) mean(is.na(sub[[v]])))),
                    collapse = ", ")))
}
# Rows dropped in included countries, per country (imputation 1)
d1 <- cbind(mice::complete(imp, 1), analytic[, country_cols, drop = FALSE])
needed <- spec_vars(baseline)
cc <- stats::complete.cases(d1[, needed])
drop_tab <- table(d1$country[!cc])
drop_tab <- drop_tab[drop_tab > 0]
cat("Rows dropped by complete.cases (imputation 1), by country:\n"); print(drop_tab)
cat("Residual NA in imputed individual vars (imp 1):\n"); print(colSums(is.na(mice::complete(imp, 1))))

# run_spec once
set.seed(specs$settings$seed)
res <- run_spec(baseline, analytic, imp, specs$settings)
cat("\nrun_spec row:\n")
for (k in names(res)) cat(sprintf("  %s: %s\n", k, if (is.numeric(res[[k]])) format(res[[k]], digits = 17) else as.character(res[[k]])))
saveRDS(res, file.path(out_dir, "run_spec_row.rds"))
write.csv(res, file.path(out_dir, "run_spec_row.csv"), row.names = FALSE)

# Pool from the per-imputation table to cross-check
p <- pool_rubin(tab$estimate, tab$std_error)
cat(sprintf("\nPooled from table: b=%.17g se=%.17g df=%.17g\n", p$estimate, p$std_error, p$df))
cat(sprintf("Pooled == run_spec: b %s, se %s\n", identical(p$estimate, res$estimate), identical(p$std_error, res$std_error)))

reported <- c(estimate = -0.2579614, std_error = 0.09196927, p_value = 0.005035, ci_lower = -0.4382216, ci_upper = -0.07770113,
              n_obs = 130623, n_groups = 77)
cmp <- data.frame(quantity = names(reported), reported_07 = unname(reported),
                  run_spec = vapply(names(reported), function(k) as.numeric(res[[k]]), numeric(1)))
cmp$run_spec_17 <- format(cmp$run_spec, digits = 17)
cmp$diff <- cmp$run_spec - cmp$reported_07
print(cmp, row.names = FALSE)

# Compare with the committed-to-disk results/baseline_comparison.csv (read-only)
bc <- read.csv("results/baseline_comparison.csv")
bc$run_spec_now <- vapply(bc$quantity, function(k) as.numeric(res[[k]]), numeric(1))
bc$identical <- bc$rebuilt == bc$run_spec_now
cat("\nresults/baseline_comparison.csv vs run_spec now (full precision):\n")
print(format(bc, digits = 17), row.names = FALSE)
cat("Session:\n"); print(sessionInfo()$otherPkgs$lme4$Version)
