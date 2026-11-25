# Write the COS results file, results/results_IBYR.csv, from the multiverse
# results. Fits no models.
# Input:  results/multiverse_results.csv (R/08_run_multiverse.R)
# Output: results/results_IBYR.csv, in the COS Results File Specification
#         (codebook sheet): UTF-8, comma-delimited, one row per specification,
#         the 29 columns of the specification's results sheet in that order,
#         then the paper-specific additions a01 and a02 after d09. Blank cells
#         where a quantity does not exist.
#
# Mapping decisions (analyst, 2026-11-25):
# - effect_size is our standardized interaction, b x SD(att_cwc) x
#   SD(democracy, countries) / SD(life_satisfaction); effect_size_measure is
#   "other", described in the outcome report.
# - se_procedure, se_unit, se_n_units are blank: the fitting command (lme4)
#   produced the standard errors; for the imputed specifications they are
#   pooled with Rubin's rules, explained in the outcome report.
# - df1 is the Rubin (1987) df for the t statistics of imputed
#   specifications and blank for the z statistics of complete-case ones.

source("R/utils.R")

specs <- read_specs()
res <- utils::read.csv(file.path(paths$results, "multiverse_results.csv"), stringsAsFactors = FALSE)
grid <- build_spec_grid(specs)
stopifnot(nrow(res) == nrow(grid), setequal(res$spec_id, grid$spec_id))
res <- res[match(grid$spec_id, res$spec_id), ]

spec_header <- c("paper_id", "analyst", "spec_id", "is_baseline",
                 "d01", "d02", "d03", "d04", "d05", "d06", "d07", "d08", "d09",
                 "n_analytic", "estimate", "estimate_std", "se", "test_stat", "test_stat_type",
                 "df1", "df2", "effect_size", "effect_size_measure", "p_value",
                 "status", "error_message", "se_procedure", "se_unit", "se_n_units")
additions <- c("a01", "a02")
varied_d <- intersect(sprintf("d%02d", 1:9), names(specs$dimensions))
stopifnot(setequal(c(varied_d, additions), names(specs$dimensions)))

ok <- res$converged %in% TRUE
num_or_blank <- function(x, keep) ifelse(keep, as.numeric(x), NA_real_)   # NA is written as a blank cell
test_type <- ifelse(grepl("^t ", res$statistic_type), "t", ifelse(grepl("^z ", res$statistic_type), "z", "other"))

out <- data.frame(
  paper_id = specs$paper_id,
  analyst = "Aleksandar Tomašević",
  spec_id = as.integer(sub("^.*_", "", res$spec_id)),
  is_baseline = as.integer(res$is_baseline %in% TRUE),
  stringsAsFactors = FALSE
)
for (d in sprintf("d%02d", 1:9)) out[[d]] <- if (d %in% varied_d) res[[d]] else ""
out$n_analytic     <- ifelse(ok, as.integer(res$n_obs), NA_integer_)
out$estimate       <- num_or_blank(res$estimate, ok)
out$estimate_std   <- ifelse(ok, 0L, NA_integer_)
out$se             <- num_or_blank(res$std_error, ok)
out$test_stat      <- num_or_blank(res$statistic, ok)
out$test_stat_type <- ifelse(ok, test_type, "")
out$df1            <- num_or_blank(res$df, ok & test_type == "t" & is.finite(res$df))
out$df2            <- NA_real_
out$effect_size    <- num_or_blank(res$effect_size, ok)
out$effect_size_measure <- ifelse(ok & !is.na(res$effect_size), "other", "")
out$p_value        <- num_or_blank(res$p_value, ok)
out$status         <- ifelse(ok, "ok", "nonconvergence")
out$error_message  <- ifelse(ok, "", res$failure_reason)
out$se_procedure   <- ""
out$se_unit        <- ""
out$se_n_units     <- NA_integer_
for (a in additions) out[[a]] <- res[[a]]
out <- out[, c(spec_header[1:13], additions, spec_header[14:length(spec_header)])]

# Checks against the specification
stopifnot(
  nrow(out) == 48, identical(out$spec_id, 1:48), sum(out$is_baseline) == 1,
  out$is_baseline[out$spec_id == 1] == 1,
  all(out$status %in% c("ok", "nonconvergence", "singular", "insufficient_n", "degenerate", "not_estimable", "other")),
  all(out$test_stat_type[out$status == "ok"] %in% c("t", "z")),
  all(grepl("^(orig|alt)_[a-z0-9_]+$", unlist(out[, c(varied_d, additions)]))),
  all(out[, setdiff(sprintf("d%02d", 1:9), varied_d)] == ""),
  !anyNA(out$estimate[out$status == "ok"]), all(is.na(out$df1[out$test_stat_type == "z"]))
)

ensure_dir(paths$results)
f <- file.path(paths$results, sprintf("results_%s.csv", specs$paper_id))
con <- file(f, open = "w", encoding = "UTF-8")
utils::write.csv(out, con, row.names = FALSE, na = "")
close(con)
cat(sprintf("Wrote %s: %d rows, %d columns; status: %s\n", f, nrow(out), ncol(out),
            paste(names(table(out$status)), table(out$status), collapse = ", ")))
