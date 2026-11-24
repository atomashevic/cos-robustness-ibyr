# Summarize the multiverse results for the outcome report. Fits no models.
# Every number quoted from the multiverse in reports/claims.md comes from here.
# Inputs:  results/multiverse_results.csv (R/08_run_multiverse.R),
#          data/derived/analytic.rds, data/derived/imputations.rds (only to list
#          the countries each specification's model frame excludes)
# Outputs: results/multiverse_summary.csv        overall counts and ranges
#          results/multiverse_by_dimension.csv   per option: median and range
#          results/multiverse_paired_changes.csv per dimension: paired changes
#          results/multiverse_d02_by_cell.csv    complete cases minus MI, per cell
#          results/multiverse_excluded_countries.csv  per specification (prereg d01)
#
# Paired change: for each specification with a non-original option on one
# dimension, the difference from the specification that has the original
# option on that dimension and the same options on all others.

source("R/06_fit_spec.R")   # spec_vars(), DEMOCRACY, ITEMS; loads lme4 but fits nothing
suppressPackageStartupMessages(library(mice))

specs <- read_specs()
res   <- utils::read.csv(file.path(paths$results, "multiverse_results.csv"), stringsAsFactors = FALSE)
grid  <- build_spec_grid(specs)
dims  <- names(specs$dimensions)
stopifnot(nrow(res) == nrow(grid), setequal(res$spec_id, grid$spec_id))
ok <- res[res$converged %in% TRUE, ]
ensure_dir(paths$results)

# Overall
ci_excl0 <- ok$ci_upper < 0 | ok$ci_lower > 0
cells <- unique(ok[, setdiff(dims, c("a02", "d06"))])
summary_tab <- data.frame(
  quantity = c(
    "specifications", "converged", "not converged",
    "estimate negative", "95% CI excludes 0", "p < .05", "p < .01",
    "estimate min", "estimate median", "estimate max",
    "effect_size min", "effect_size median", "effect_size max",
    "statistic (t or z) min", "statistic (t or z) max",
    "p min", "p max",
    "distinct d04 x a01 x d02 cells (a02 and d06 held aside)"),
  value = c(
    nrow(res), nrow(ok), nrow(res) - nrow(ok),
    sum(ok$estimate < 0), sum(ci_excl0), sum(ok$p_value < .05), sum(ok$p_value < .01),
    min(ok$estimate), stats::median(ok$estimate), max(ok$estimate),
    min(ok$effect_size), stats::median(ok$effect_size), max(ok$effect_size),
    min(ok$statistic), max(ok$statistic),
    min(ok$p_value), max(ok$p_value),
    nrow(cells))
)
utils::write.csv(summary_tab, file.path(paths$results, "multiverse_summary.csv"), row.names = FALSE)

# Per option
by_dim <- do.call(rbind, lapply(dims, function(d) do.call(rbind, lapply(split(ok, ok[[d]]), function(x) data.frame(
  dimension = d, option = x[[d]][1], n = nrow(x),
  estimate_median = stats::median(x$estimate), estimate_min = min(x$estimate), estimate_max = max(x$estimate),
  effect_size_median = stats::median(x$effect_size), statistic_median = stats::median(x$statistic),
  p_median = stats::median(x$p_value), p_max = max(x$p_value),
  n_obs = paste(sort(unique(x$n_obs)), collapse = "/"), n_groups = paste(sort(unique(x$n_groups)), collapse = "/"))))))
utils::write.csv(by_dim, file.path(paths$results, "multiverse_by_dimension.csv"), row.names = FALSE)

# Paired changes
orig_of <- vapply(dims, function(d) grep("^orig_", names(specs$dimensions[[d]]$options), value = TRUE), character(1))
paired <- do.call(rbind, lapply(dims, function(d) {
  others <- setdiff(dims, d)
  base <- ok[ok[[d]] == orig_of[[d]], c(others, "estimate", "effect_size", "statistic")]
  alt  <- ok[ok[[d]] != orig_of[[d]], c(others, d, "estimate", "effect_size", "statistic")]
  m <- merge(alt, base, by = others, suffixes = c("", "_orig"))
  do.call(rbind, lapply(split(m, m[[d]]), function(x) data.frame(
    dimension = d, option = x[[d]][1], reference = orig_of[[d]], pairs = nrow(x),
    estimate_change_mean = mean(x$estimate - x$estimate_orig),
    estimate_abs_change_mean = mean(abs(x$estimate - x$estimate_orig)),
    estimate_abs_change_max = max(abs(x$estimate - x$estimate_orig)),
    effect_size_abs_change_mean = mean(abs(x$effect_size - x$effect_size_orig)),
    abs_statistic_change_mean = mean(abs(abs(x$statistic) - abs(x$statistic_orig))))))
}))
utils::write.csv(paired, file.path(paths$results, "multiverse_paired_changes.csv"), row.names = FALSE)

# Complete cases minus MI, per d04 x a01 x a02 x d06 cell, summarized by a01
others <- setdiff(dims, "d02")
d02 <- merge(ok[ok$d02 == "alt_complete_case", c(others, "estimate", "n_groups")],
             ok[ok$d02 == "orig_mi", c(others, "estimate", "n_groups")],
             by = others, suffixes = c("_cc", "_mi"))
d02$cc_minus_mi <- d02$estimate_cc - d02$estimate_mi
d02_cell <- do.call(rbind, lapply(split(d02, d02$a01), function(x) data.frame(
  a01 = x$a01[1], pairs = nrow(x), cc_minus_mi_min = min(x$cc_minus_mi), cc_minus_mi_max = max(x$cc_minus_mi),
  n_groups_cc = paste(unique(x$n_groups_cc), collapse = "/"), n_groups_mi = paste(unique(x$n_groups_mi), collapse = "/"))))
utils::write.csv(d02_cell, file.path(paths$results, "multiverse_d02_by_cell.csv"), row.names = FALSE)

# Excluded countries per specification (complete cases on the specification's
# variables; identical in every imputation because country-level variables are
# not imputed and the imputed data have no missing values)
analytic <- readRDS(file.path(paths$derived, "analytic.rds"))
imp      <- readRDS(file.path(paths$derived, "imputations.rds"))
country_cols <- setdiff(names(analytic), names(imp$data))
imp1 <- cbind(mice::complete(imp, 1), analytic[, country_cols, drop = FALSE])
all_c <- levels(droplevels(analytic$country))
excl <- do.call(rbind, lapply(seq_len(nrow(grid)), function(i) {
  spec <- as.list(grid[i, ])
  df <- if (spec$d02 == "orig_mi") imp1 else analytic
  keep <- stats::complete.cases(df[, spec_vars(spec)])
  kept <- unique(as.character(df$country[keep]))
  ex <- setdiff(all_c, kept)
  data.frame(spec_id = spec$spec_id, d02 = spec$d02, a01 = spec$a01, n_countries = length(kept),
             excluded = if (length(ex)) paste(sort(ex), collapse = " ") else "none",
             excluded_respondents = sum(analytic$country %in% ex))
}))
stopifnot(all(excl$n_countries[match(res$spec_id, excl$spec_id)] == res$n_groups))
utils::write.csv(excl, file.path(paths$results, "multiverse_excluded_countries.csv"), row.names = FALSE)

cat("Summary:\n"); print(summary_tab, row.names = FALSE)
cat("\nPaired changes:\n"); print(paired, row.names = FALSE, digits = 4)
cat("\nComplete cases minus MI by a01:\n"); print(d02_cell, row.names = FALSE, digits = 4)
cat("\nExcluded countries:\n"); print(unique(excl[, c("d02", "a01", "n_countries", "excluded", "excluded_respondents")]), row.names = FALSE)
