# Complete-case refits: IBYR_25, 31, 37, 43, 30. Run from the repository root:
#   Rscript <scratch>/refit_cc.R <outdir> [ident]
args <- commandArgs(trailingOnly = TRUE)
outdir <- args[1]; ident <- if (length(args) > 1) args[2] else "marker"
source(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE))), "refit_common.R"))

grid <- read.csv("results/spec_grid.csv", stringsAsFactors = FALSE)
res  <- read.csv("results/multiverse_results.csv", stringsAsFactors = FALSE)
ids <- c("IBYR_25", "IBYR_31", "IBYR_37", "IBYR_43", "IBYR_30")

out <- do.call(rbind, lapply(ids, function(id) {
  spec <- as.list(grid[grid$spec_id == id, ])
  fr <- build_frame(ana, spec, cc = TRUE, ident = ident)
  summ_cc(fr, spec, id, ident)
}))

cmp <- merge(out, res[, c("spec_id", "estimate", "std_error", "statistic", "p_value", "n_obs", "n_groups")],
             by = "spec_id", suffixes = c("_mine", "_csv"))
for (v in c("estimate", "std_error", "statistic", "p_value", "n_obs", "n_groups"))
  cmp[[paste0("diff_", v)]] <- cmp[[paste0(v, "_mine")]] - cmp[[paste0(v, "_csv")]]
options(width = 250, digits = 10)
print(cmp[, c("spec_id", "ident", grep("_mine$|_csv$|^diff_", names(cmp), value = TRUE))])
print(out[, c("spec_id", "singular", "has_cmean", "has_wgi", "n_fixef", "sd_att_cwc", "warnings")])
write.csv(cmp, file.path(outdir, paste0("refit_cc_", ident, ".csv")), row.names = FALSE)
