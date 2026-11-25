# Results-file audit of results/multiverse_results.csv. Run from the repository root.
# Writes nothing into the repository. Prints aggregates only.
source("R/utils.R")
env <- check_environment()
cat("ENV:", paste(names(env), unlist(env), collapse = "; "), "\n")
source("R/06_fit_spec.R")   # defines functions only; writes nothing

SCR <- "/tmp/claude-1000/-home-aleksandar--claude-spares-spare-atuyRT/03675958-a2cc-40fa-8f5c-f2aad58a6c9a/scratchpad/multiverse_verify"
res  <- read.csv("results/multiverse_results.csv", stringsAsFactors = FALSE)
specs <- read_specs()
dims <- c("d04", "a01", "a02", "d06", "d02")

cat("\n== 1. Structure ==\n")
cat("nrow:", nrow(res), " identical(names, results_columns):", identical(names(res), results_columns), "\n")
cat("duplicate spec_id:", sum(duplicated(res$spec_id)), "\n")
g_live <- build_spec_grid(specs)
g_csv  <- read.csv("results/spec_grid.csv", stringsAsFactors = FALSE)
cat("live grid == spec_grid.csv:", isTRUE(all.equal(g_live, g_csv, check.attributes = FALSE)), "\n")
m <- merge(res[, c("spec_id", dims, "is_baseline")], g_live, by = "spec_id", suffixes = c(".r", ".g"))
cat("specs matched to grid:", nrow(m), " set equal:", setequal(res$spec_id, g_live$spec_id), "\n")
mis <- sapply(c(dims, "is_baseline"), function(k) sum(m[[paste0(k, ".r")]] != m[[paste0(k, ".g")]]))
print(mis)
cat("baseline rows:", paste(res$spec_id[res$is_baseline], collapse = ","), "\n")
cat("unique dimension combos:", nrow(unique(res[, dims])), "\n")
cat("focal_term values:", paste(unique(res$focal_term), collapse = "|"), "\n")
cat("converged table:\n"); print(table(res$converged, useNA = "ifany"))
est_cols <- c("estimate", "std_error", "statistic", "p_value", "ci_lower", "ci_upper", "effect_size", "n_obs", "n_groups")
cat("converged rows with NA in estimate cols:", sum(!complete.cases(res[res$converged, est_cols])), "\n")
cat("failure_reason non-NA:", sum(!is.na(res$failure_reason)), "\n")
cat("notes non-NA:", sum(!is.na(res$notes)), "\n")
mi <- res$d02 == "orig_mi"; cc <- !mi
cat("MI rows:", sum(mi), " CC rows:", sum(cc), "\n")
for (k in c("statistic_type", "se_procedure", "se_grouping", "se_n", "n_imputations", "effect_size_type")) {
  cat(k, " MI:", paste(unique(res[[k]][mi]), collapse = " | "), "\n   CC:", paste(unique(res[[k]][cc]), collapse = " | "), "\n")
}
cat("df MI range:", range(res$df[mi]), " df CC all NA:", all(is.na(res$df[cc])), "\n")

cat("\n== 1b. IBYR_01 vs baseline_row.csv ==\n")
b0 <- read.csv("results/baseline_row.csv", stringsAsFactors = FALSE)
cat("identical(parsed):", identical(b0, res[res$spec_id == "IBYR_01", , drop = FALSE] |> `rownames<-`(NULL)), "\n")
raw_res <- readLines("results/multiverse_results.csv"); raw_b0 <- readLines("results/baseline_row.csv")
cat("header line identical:", identical(raw_res[1], raw_b0[1]), " data line identical:", identical(raw_res[2], raw_b0[2]), "\n")

cat("\n== 2. Input checksums ==\n")
print(tools::md5sum(file.path("data/derived", c("analytic.rds", "imputations.rds"))))

cat("\n== 3. statistic, p, CI recomputed for every row ==\n")
st <- res$estimate / res$std_error
p  <- ifelse(mi, 2 * pt(-abs(st), res$df), 2 * pnorm(-abs(st)))
cr <- ifelse(mi, qt(0.975, res$df), qnorm(0.975))
lo <- res$estimate - cr * res$std_error; hi <- res$estimate + cr * res$std_error
rel <- function(a, b) max(abs(a - b) / pmax(abs(b), 1e-300))
cat(sprintf("max rel diff: statistic %.3g  p %.3g  ci_lower %.3g  ci_upper %.3g\n",
            rel(res$statistic, st), rel(res$p_value, p), rel(res$ci_lower, lo), rel(res$ci_upper, hi)))
cat("all CI exclude 0:", all(res$ci_upper < 0), " all estimates negative:", all(res$estimate < 0), "\n")
cat(sprintf("estimate range %.4f to %.4f ; p range %.4f to %.4f ; median est %.4f ; p<.01: %d\n",
            min(res$estimate), max(res$estimate), min(res$p_value), max(res$p_value), median(res$estimate), sum(res$p_value < .01)))
cat(sprintf("p range MI %.4f to %.4f ; CC %.4f to %.4f\n", min(res$p_value[mi]), max(res$p_value[mi]), min(res$p_value[cc]), max(res$p_value[cc])))
cat("statistic_type agrees with d02:", all(grepl("Rubin", res$statistic_type[mi])) && all(grepl("^z", res$statistic_type[cc])), "\n")

cat("\n== 4. IBYR_01 re-pooled from baseline_per_imputation.csv ==\n")
pi <- read.csv("results/baseline_per_imputation.csv", stringsAsFactors = FALSE)
pr <- pool_rubin(pi$estimate, pi$std_error)
r1 <- res[res$spec_id == "IBYR_01", ]
cat(sprintf("pooled est %.15g (file %.15g); se %.15g (file %.15g); df %.10g (file %.10g)\n",
            pr$estimate, r1$estimate, pr$std_error, r1$std_error, pr$df, r1$df))
cat(sprintf("mean per-imputation effect_size %.15g (file %.15g)\n", mean(pi$effect_size), r1$effect_size))
cat("per-imp n_obs unique:", unique(pi$n_obs), " n_groups unique:", unique(pi$n_groups), " m:", nrow(pi), "\n")

cat("\n== 5. N per specification (rule 8) ==\n")
analytic <- readRDS("data/derived/analytic.rds")
imp <- readRDS("data/derived/imputations.rds")
cat("analytic rows:", nrow(analytic), " countries:", nlevels(droplevels(analytic$country)), " imp$m:", imp$m, "\n")
country_cols <- setdiff(names(analytic), names(imp$data))
# Own variable list, written independently of spec_vars()
own_vars <- function(s) {
  items <- if (s$a01 == "orig_three_items") c("regime_strong_leader", "regime_experts", "regime_army") else c("regime_strong_leader", "regime_army")
  dem <- switch(s$d04, orig_vdem2020 = "dem_vdem2020", alt_vdem_fieldwork = "dem_vdem_fieldwork", alt_vdem_libdem2020 = "dem_vdem_libdem2020")
  gov <- if (s$d06 == "orig_full") c("gov_effectiveness", "pol_stability", "control_corruption") else NULL
  c("life_satisfaction", items, "sex", "age", "education", "marital_status", "employment", dem, "gdp_pc_ppp", "income_group", "region", gov, "country")
}
nrow_chk <- list()
comp <- lapply(seq_len(imp$m), function(i) cbind(mice::complete(imp, i), analytic[, country_cols, drop = FALSE]))
for (i in seq_len(nrow(res))) {
  s <- as.list(res[i, c("spec_id", dims)])
  v1 <- spec_vars(s); v2 <- own_vars(s)
  stopifnot(setequal(v1, v2))
  if (s$d02 == "orig_mi") {
    ns <- vapply(comp, function(d) sum(complete.cases(d[, v1])), integer(1))
    gs <- vapply(comp, function(d) length(unique(d$country[complete.cases(d[, v1])])), integer(1))
  } else {
    ns <- sum(complete.cases(analytic[, v1])); gs <- length(unique(analytic$country[complete.cases(analytic[, v1])]))
  }
  nrow_chk[[i]] <- data.frame(spec_id = s$spec_id, d02 = s$d02, a01 = s$a01, n_file = res$n_obs[i], n_min = min(ns), n_max = max(ns),
                              g_file = res$n_groups[i], g_min = min(gs), g_max = max(gs))
}
nc <- do.call(rbind, nrow_chk)
cat("rows where n_obs != recomputed (or N varies across imputations):", sum(nc$n_file != nc$n_min | nc$n_min != nc$n_max), "\n")
cat("rows where n_groups != recomputed:", sum(nc$g_file != nc$g_min | nc$g_min != nc$g_max), "\n")
print(unique(nc[, c("d02", "a01", "n_file", "n_min", "n_max", "g_file", "g_min")]), row.names = FALSE)
# Dropped countries per (d02, a01); aggregates only (country codes and counts)
allc <- levels(droplevels(analytic$country))
for (a in c("orig_three_items", "alt_two_items")) {
  s <- list(d04 = "orig_vdem2020", a01 = a, a02 = "orig_no_context", d06 = "orig_full", d02 = "alt_complete_case")
  v <- spec_vars(s); keep <- complete.cases(analytic[, v])
  drop <- setdiff(allc, unique(as.character(analytic$country[keep])))
  cat("CC", a, "countries dropped:", paste(sprintf("%s(%d)", drop, vapply(drop, function(cn) sum(analytic$country == cn), integer(1))), collapse = ", "), "\n")
  # does d06 or d04 change N in CC?
  for (d6 in c("orig_full", "alt_no_governance")) for (d4 in names(DEMOCRACY)) {
    s2 <- s; s2$d06 <- d6; s2$d04 <- d4
    cat(sprintf("   %s %s %s: N=%d\n", a, d6, d4, sum(complete.cases(analytic[, spec_vars(s2)]))))
  }
  s$d02 <- "orig_mi"; dm <- setdiff(allc, unique(as.character(comp[[1]]$country[complete.cases(comp[[1]][, v])])))
  cat("MI", a, "countries dropped (imp 1):", paste(dm, collapse = ", "), "\n")
}
# Items fully missing by country in observed data
items3 <- c("regime_strong_leader", "regime_experts", "regime_army")
fm <- sapply(items3, function(it) tapply(is.na(analytic[[it]]), analytic$country, mean))
fm <- fm[rowSums(fm == 1) > 0, , drop = FALSE]
cat("countries with an item 100% missing in observed data:\n"); print(round(fm, 3))
cat("observed % missing regime items:", round(100 * colMeans(is.na(analytic[, items3])), 2), "\n")
cat("observed respondents with any regime item missing (%):", round(100 * mean(!complete.cases(analytic[, items3])), 2), "\n")
if (nrow(fm)) {
  for (cn in rownames(fm)) {
    it <- colnames(fm)[fm[cn, ] == 1]
    vals <- unlist(lapply(comp, function(d) d[[it]][d$country == cn]))
    cat(sprintf("  imputed %s in %s: n per imputation %d, mean over all imputations %.3f, observed overall mean %.3f\n",
                it, cn, sum(comp[[1]]$country == cn), mean(as.numeric(vals)), mean(as.numeric(analytic[[it]]), na.rm = TRUE)))
  }
}

cat("\n== 6. Effect size recomputed ==\n")
k_of <- function(dat) sd(dat$att_cwc) * sd(tapply(dat$democracy, dat$country, mean)) / sd(dat$life_satisfaction)
es_chk <- list()
for (i in which(cc)) {
  s <- as.list(res[i, c("spec_id", dims)])
  dat <- prepare_spec_data(analytic, s)
  es_chk[[length(es_chk) + 1]] <- data.frame(spec_id = s$spec_id, es_file = res$effect_size[i], es_recomp = res$estimate[i] * k_of(dat), nrow_frame = nrow(dat))
}
ec <- do.call(rbind, es_chk)
cat(sprintf("CC rows checked: %d ; max rel diff effect_size %.3g ; frame rows == n_obs: %s\n",
            nrow(ec), max(abs(ec$es_file - ec$es_recomp) / abs(ec$es_recomp)), all(ec$nrow_frame == res$n_obs[cc])))
# IBYR_01 imputation 1: per-imputation effect size from b in baseline_per_imputation.csv
d1 <- prepare_spec_data(comp[[1]], as.list(r1[, c("spec_id", dims)]))
cat(sprintf("IBYR_01 imp 1 effect size recomputed %.15g vs baseline_per_imputation %.15g\n", pi$estimate[1] * k_of(d1), pi$effect_size[1]))
# MI rows: ratio effect_size/estimate should be close to k from imputation 1
kk <- sapply(which(mi), function(i) { s <- as.list(res[i, c("spec_id", dims)]); k_of(prepare_spec_data(comp[[1]], s)) })
cat(sprintf("MI rows: effect_size/estimate vs k(imp 1): max rel diff %.3g\n", max(abs(res$effect_size[mi] / res$estimate[mi] - kk) / kk)))

cat("\n== 7. Dimension effects ==\n")
cat("bit-identical (estimate, se) pairs:", sum(duplicated(res[, c("estimate", "std_error")])), "\n")
fm_s <- vapply(seq_len(nrow(res)), function(i) paste(deparse(spec_formula(as.list(res[i, dims]))), collapse = ""), character(1))
cat("distinct formulas:", length(unique(fm_s)), "\n")
cat("att_cmean in formula iff a02 alt:", all(grepl("att_cmean", fm_s) == (res$a02 == "alt_country_mean")),
    " gov in formula iff d06 full:", all(grepl("gov_effectiveness", fm_s) == (res$d06 == "orig_full")), "\n")
paired <- function(dim) {
  o <- setdiff(dims, dim); lv <- unique(res[[dim]])
  a <- res[res[[dim]] == lv[1], ]; b <- res[res[[dim]] == lv[2], ]
  mm <- merge(a, b, by = o)
  d <- mm$estimate.y - mm$estimate.x
  cat(sprintf("%s (%s minus %s): n pairs %d, |diff| min %.3g median %.3g max %.3g; mean diff %.5f\n", dim, lv[2], lv[1], nrow(mm), min(abs(d)), median(abs(d)), max(abs(d)), mean(d)))
}
for (d in c("a01", "a02", "d06", "d02")) paired(d)
# d04 three levels: range within groups of other dims
o <- setdiff(dims, "d04"); sp <- split(res$estimate, interaction(res[, o], drop = TRUE))
r4 <- vapply(sp, function(x) diff(range(x)), numeric(1))
cat(sprintf("d04 within-cell range: min %.3g median %.3g max %.3g\n", min(r4), median(r4), max(r4)))
cat("median estimate by level:\n")
for (d in dims) print(tapply(res$estimate, res[[d]], median))

cat("\n== 8. Log ==\n")
lg <- readLines("results/multiverse_run.log")
rl <- grep("^\\[[0-9:]+\\] IBYR_", lg, value = TRUE)
ids <- sub("^\\[[0-9:]+\\] (IBYR_[0-9]+).*", "\\1", rl)
bl <- as.numeric(sub(".*b=(-?[0-9.]+).*", "\\1", rl))
cat("run lines:", length(rl), " ids in grid order:", identical(ids, g_live$spec_id), "\n")
cat("log b equals round(estimate,3):", all(bl == round(res$estimate[match(ids, res$spec_id)], 3)), "\n")
cat("log converged all TRUE:", all(grepl("converged=TRUE", rl)), "\n")
other <- lg[!lg %in% rl]
cat("non-run lines:\n"); writeLines(paste("  ", other))
si <- readLines("results/sessionInfo.txt")
cat("sessionInfo lme4/Matrix/lavaan/mice lines:\n"); writeLines(grep("lme4|Matrix_|lavaan|mice", si, value = TRUE))

cat("\n== 9. Direct warnings check on two CC fits ==\n")
for (id in c("IBYR_25", "IBYR_30")) {
  s <- as.list(res[res$spec_id == id, c("spec_id", dims)])
  f <- fit_one(prepare_spec_data(analytic, s), s, specs$settings)
  rr <- res[res$spec_id == id, ]
  cat(sprintf("%s: ok %s; est %.15g (file %.15g); se %.15g (file %.15g); n %d; singular %s; warnings: %s\n",
              id, f$ok, f$estimate, rr$estimate, f$std_error, rr$std_error, f$n_obs, f$singular,
              if (length(f$warnings)) paste(f$warnings, collapse = " || ") else "none"))
}
write.csv(nc, file.path(SCR, "n_check.csv"), row.names = FALSE)
write.csv(ec, file.path(SCR, "effect_size_check_cc.csv"), row.names = FALSE)
cat("\nDONE\n")
