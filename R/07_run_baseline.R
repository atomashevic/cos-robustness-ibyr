# Run the baseline specification and compare it with Table 1.
# Blocked until the plan is registered.
# Outputs: results/baseline_comparison.csv (published vs rebuilt),
#          results/baseline_row.csv (the full results row, incl. df and notes),
#          results/baseline_run_info.txt (environment, input checksums,
#          countries excluded from the model; preregistration d01 requires
#          excluded countries to be reported).

source("R/06_fit_spec.R")

specs <- read_specs()
check_registered(specs)
env <- check_environment()
cat("Environment:", paste(names(env), unlist(env), sep = " ", collapse = "; "), "\n")

analytic <- readRDS(file.path(paths$derived, "analytic.rds"))
imp      <- readRDS(file.path(paths$derived, "imputations.rds"))
grid     <- build_spec_grid(specs)
baseline <- as.list(grid[grid$is_baseline, ])

set.seed(specs$settings$seed)
res <- run_spec(baseline, analytic, imp, specs$settings)

published <- c(estimate = -0.23, std_error = 0.08, p_value = 0.002, ci_lower = -0.38, ci_upper = -0.09,
               n_obs = 131846, n_groups = 78)
comparison <- data.frame(
  quantity  = names(published),
  published = unname(published),
  rebuilt   = vapply(names(published), function(k) as.numeric(res[[k]]), numeric(1))
)
comparison$difference <- comparison$rebuilt - comparison$published

ensure_dir(paths$results)
write.csv(comparison, file.path(paths$results, "baseline_comparison.csv"), row.names = FALSE)
write.csv(res[, results_columns], file.path(paths$results, "baseline_row.csv"), row.names = FALSE)
print(comparison, row.names = FALSE)

# Countries in the analytic sample that the baseline model frame drops
# (complete cases on the specification's variables; same in every imputation
# because country-level variables are not imputed).
country_cols <- setdiff(names(analytic), names(imp$data))
frame1 <- prepare_spec_data(cbind(mice::complete(imp, 1), analytic[, country_cols, drop = FALSE]), baseline)
excluded <- setdiff(levels(droplevels(analytic$country)), levels(frame1$country))
excl_n <- vapply(excluded, function(cn) sum(analytic$country == cn), integer(1))
excl_txt <- if (length(excluded)) paste(sprintf("%s (%d respondents)", excluded, excl_n), collapse = ", ") else "none"
cat("Countries excluded from the baseline model:", excl_txt, "\n")

info <- c(
  sprintf("run: %s", format(Sys.time(), "%Y-%m-%d %H:%M:%S %Z")),
  paste("environment:", paste(names(env), unlist(env), sep = " ", collapse = "; ")),
  sprintf("md5 %s: %s", file.path(paths$derived, c("analytic.rds", "imputations.rds")),
          unname(tools::md5sum(file.path(paths$derived, c("analytic.rds", "imputations.rds"))))),
  sprintf("pooling: %s; df = %.3f", res$se_procedure, res$df),
  sprintf("converged: %s; notes: %s", res$converged, res$notes %||% NA),
  sprintf("model N: %d respondents, %d countries", as.integer(res$n_obs), as.integer(res$n_groups)),
  paste("countries excluded from the model:", excl_txt)
)
writeLines(info, file.path(paths$results, "baseline_run_info.txt"))
cat("\nReport the gap as a result. Do not adjust the pipeline to close it (README.md, rule 5).\n")
