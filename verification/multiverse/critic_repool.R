# Critic: re-pool independent per-imputation refits with Rubin (1987) df
# (pool_rubin from R/utils.R) and compare with results/multiverse_results.csv.
source("R/utils.R"); invisible(check_environment())
S <- commandArgs(trailingOnly = TRUE)[1]; ids <- commandArgs(trailingOnly = TRUE)[-1]
r <- read.csv("results/multiverse_results.csv", stringsAsFactors = FALSE)
options(digits = 12, width = 200)
for (id in ids) {
  per <- read.csv(file.path(S, paste0("refit_mi_", id, "_marker_per_imputation.csv")))
  p <- pool_rubin(per$estimate, per$se); row <- r[r$spec_id == id, ]
  st <- p$estimate / p$std_error; pv <- 2 * pt(-abs(st), p$df)
  cat(sprintf("%s m=%d est %.12f (csv %.12f, diff %.2e) se %.12f (diff %.2e) df %.3f (csv %.3f) p %.10f (csv %.10f) n %s groups %s singular %d warnings %d\n",
    id, nrow(per), p$estimate, row$estimate, p$estimate - row$estimate, p$std_error, p$std_error - row$std_error,
    p$df, row$df, pv, row$p_value, paste(unique(per$n_obs), collapse=","), paste(unique(per$n_groups), collapse=","),
    sum(per$singular), sum(per$n_warn)))
}
