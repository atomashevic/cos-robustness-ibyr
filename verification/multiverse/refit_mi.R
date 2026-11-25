# Imputed refit of one specification, pooled with mice::pool. Run from repo root:
#   Rscript <scratch>/refit_mi.R <outdir> <spec_id> [ident]
args <- commandArgs(trailingOnly = TRUE)
outdir <- args[1]; id <- args[2]; ident <- if (length(args) > 2) args[3] else "marker"
source(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE))), "refit_common.R"))

grid <- read.csv("results/spec_grid.csv", stringsAsFactors = FALSE)
res  <- read.csv("results/multiverse_results.csv", stringsAsFactors = FALSE)
spec <- as.list(grid[grid$spec_id == id, ])
stopifnot(spec$d02 == "orig_mi")

imp <- readRDS("data/derived/imputations.rds")
stopifnot(imp$m == specs$settings$n_imputations)

# Row alignment: observed cells and country must equal analytic.rds.
idv <- setdiff(names(imp$data), "country")
stopifnot(nrow(imp$data) == nrow(ana), identical(as.character(imp$data$country), as.character(ana$country)))
for (v in idv) {
  x <- imp$data[[v]]; y <- ana[[v]]
  stopifnot(identical(is.na(x), is.na(y)))
  ok <- !is.na(x)
  stopifnot(all(as.character(x[ok]) == as.character(y[ok])))
}
cat("row alignment of imp$data with analytic.rds: OK\n")

ctry_cols <- setdiff(names(ana), idv)
fits <- vector("list", imp$m); per <- vector("list", imp$m); allmsgs <- character(0)
for (i in seq_len(imp$m)) {
  ci <- mice::complete(imp, i)
  stopifnot(!anyNA(ci))
  d <- cbind(as.data.frame(ana[, ctry_cols]), ci[, idv])
  fr <- build_frame(d, spec, cc = FALSE, ident = ident)
  f <- fit_model(fr, spec)
  fits[[i]] <- f$fit
  allmsgs <- c(allmsgs, f$msgs)
  per[[i]] <- data.frame(imp = i, estimate = fixef(f$fit)[focal],
                         se = sqrt(diag(as.matrix(vcov(f$fit))))[focal],
                         n_obs = nobs(f$fit), n_groups = ngrps(f$fit)["country"],
                         singular = isSingular(f$fit), sd_att_cwc = sd(fr$att_cwc),
                         n_warn = length(f$msgs))
  cat("imputation", i, "done\n")
}
per <- do.call(rbind, per)
pl <- mice::pool(fits)
sm <- summary(pl, conf.int = TRUE)
row <- sm[sm$term == focal, ]
options(width = 250, digits = 10)
print(per, row.names = FALSE)
print(row)
cat("dfcom used:", pl$pooled$dfcom[pl$pooled$term == focal], "\n")
cat("warnings/messages:", paste(unique(allmsgs), collapse = " | "), "\n")

csv <- res[res$spec_id == id, ]
cmp <- data.frame(spec_id = id, ident = ident,
  quantity = c("estimate", "std_error", "statistic", "df", "p_value", "ci_lower", "ci_upper", "n_obs", "n_groups"),
  mine = c(row$estimate, row$std.error, row$statistic, row$df, row$p.value, row[["2.5 %"]], row[["97.5 %"]],
           unique(per$n_obs), unique(per$n_groups)),
  csv = c(csv$estimate, csv$std_error, csv$statistic, csv$df, csv$p_value, csv$ci_lower, csv$ci_upper,
          csv$n_obs, csv$n_groups))
cmp$diff <- cmp$mine - cmp$csv
print(cmp)
write.csv(cmp, file.path(outdir, paste0("refit_mi_", id, "_", ident, ".csv")), row.names = FALSE)
write.csv(per, file.path(outdir, paste0("refit_mi_", id, "_", ident, "_per_imputation.csv")), row.names = FALSE)
