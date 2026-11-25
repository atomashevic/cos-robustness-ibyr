# Critic: per-dimension paired shifts on raw, standardized and t scales.
source("R/utils.R"); invisible(check_environment())
r <- read.csv("results/multiverse_results.csv", stringsAsFactors = FALSE)
r$t <- r$estimate / r$std_error
dims <- c("d04","a01","a02","d06","d02")
pairs <- function(dim, from, to) {
  others <- setdiff(dims, dim)
  a <- r[r[[dim]] == from, ]; b <- r[r[[dim]] == to, ]
  m <- merge(a, b, by = others, suffixes = c(".f", ".t"))
  data.frame(dim = dim, to = to, n = nrow(m),
    raw_mean = mean(abs(m$estimate.t - m$estimate.f)), raw_max = max(abs(m$estimate.t - m$estimate.f)),
    rel_mean = mean(abs(m$estimate.t / m$estimate.f - 1)),
    es_mean = mean(abs(m$effect_size.t - m$effect_size.f)),
    es_rel_mean = mean(abs(m$effect_size.t / m$effect_size.f - 1)),
    t_mean = mean(abs(m$t.t - m$t.f)), t_min = min(m$t.t - m$t.f), t_max = max(m$t.t - m$t.f),
    se_rel_mean = mean(m$std_error.t / m$std_error.f - 1))
}
out <- rbind(pairs("a01","orig_three_items","alt_two_items"),
             pairs("d04","orig_vdem2020","alt_vdem_libdem2020"),
             pairs("d04","orig_vdem2020","alt_vdem_fieldwork"),
             pairs("d02","orig_mi","alt_complete_case"),
             pairs("a02","orig_no_context","alt_country_mean"),
             pairs("d06","orig_full","alt_no_governance"))
options(width = 250, digits = 4); print(out, row.names = FALSE)
cat("\n|t| range:", range(abs(r$t)), "\n")
cat("effect_size range:", range(r$effect_size), "\n")
# distinct cells after collapsing a02 and d06
key <- paste(r$d04, r$a01, r$d02)
cat("distinct (d04,a01,d02) cells:", length(unique(key)), "\n")
agg <- aggregate(cbind(estimate, p_value) ~ d04 + a01 + d02, r, function(x) diff(range(x)))
cat("max within-cell range of estimate over a02 x d06:", max(agg$estimate), " p:", max(agg$p_value), "\n")
# medians quoted in claims.md
cat("median all:", median(r$estimate), "\n")
print(aggregate(estimate ~ a01, r, median)); print(aggregate(estimate ~ d04, r, median)); print(aggregate(estimate ~ d02, r, median))
print(aggregate(estimate ~ d02 + a01, r, median))
cat("p < .01:", sum(r$p_value < .01), "\n")
# Published comparison: author's CC b=-0.27 vs MI -0.23; ours
b <- r$estimate[r$spec_id %in% c("IBYR_01","IBYR_25")]; cat("IBYR_01, IBYR_25:", b, " CC minus MI:", b[2]-b[1], "(published -0.27 - -0.23 = -0.04)\n")
# Country-level SD of the democracy measures
a <- readRDS("data/derived/analytic.rds")
a <- a[!is.na(a$gdp_pc_ppp), ]
for (v in c("dem_vdem2020","dem_vdem_libdem2020","dem_vdem_fieldwork")) {
  cm <- tapply(a[[v]], a$country, mean); cat(v, "country SD", sd(cm, na.rm=TRUE), " n", sum(!is.na(cm)), "\n") }
cat("cor EDI2020 vs LDI2020 (countries):", cor(tapply(a$dem_vdem2020, a$country, mean), tapply(a$dem_vdem_libdem2020, a$country, mean), use="complete"), "\n")
