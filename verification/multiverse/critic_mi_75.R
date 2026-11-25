# Critic diagnostic (not a specification): MI pooled estimate restricted to the
# 75 complete-case countries (drop EGY, TUR), to split the d02 contrast into a
# country-set part and a missing-data part. Uses project functions read-only.
# Run from repo root: Rscript <this> <spec_id>
args <- commandArgs(trailingOnly = TRUE); id <- args[1]
source("R/06_fit_spec.R")
env <- check_environment(); cat("lme4", env$lme4, "\n")
specs <- read_specs()
analytic <- readRDS(file.path(paths$derived, "analytic.rds"))
imp <- readRDS(file.path(paths$derived, "imputations.rds"))
grid <- build_spec_grid(specs)
spec <- as.list(grid[grid$spec_id == id, ]); stopifnot(spec$d02 == "orig_mi")
country_cols <- setdiff(names(analytic), names(imp$data))
drop <- c("EGY", "TUR")
res <- lapply(seq_len(imp$m), function(i) {
  d <- cbind(mice::complete(imp, i), analytic[, country_cols, drop = FALSE])
  d <- d[!as.character(d$country) %in% drop, ]
  f <- fit_one(prepare_spec_data(d, spec), spec, specs$settings)
  stopifnot(f$ok)
  data.frame(imp = i, est = f$estimate, se = f$std_error, n = f$n_obs, g = f$n_groups,
             sing = f$singular, nwarn = length(f$warnings), warn = paste(f$warnings, collapse = " | "))
})
res <- do.call(rbind, res)
p <- pool_rubin(res$est, res$se)
options(digits = 10, width = 200)
print(res)
cat(sprintf("%s MI restricted to 75 countries: estimate %.10f se %.10f df %.2f n %d groups %d\n",
            id, p$estimate, p$std_error, p$df, unique(res$n), unique(res$g)))
