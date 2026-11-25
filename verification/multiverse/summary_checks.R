# Checks of the reported summary against results/multiverse_results.csv. Run from repo root.
source("R/utils.R"); invisible(check_environment())
r <- read.csv("results/multiverse_results.csv", stringsAsFactors = FALSE)
options(digits = 10, width = 200)
cat("rows:", nrow(r), " converged:", sum(r$converged), " negative:", sum(r$estimate < 0),
    " CI excludes 0:", sum(r$ci_upper < 0), "\n")
cat("estimate range:", range(r$estimate), "\n"); cat("p range:", range(r$p_value), "\n")
cat("argmax |est|:", r$spec_id[which.max(abs(r$estimate))], " argmin |est|:", r$spec_id[which.min(abs(r$estimate))],
    " max p:", r$spec_id[which.max(r$p_value)], " min p:", r$spec_id[which.min(r$p_value)], "\n")
dims <- c("d04", "a01", "a02", "d06", "d02")
paired <- function(dim, a, b) {
  oth <- setdiff(dims, dim)
  A <- r[r[[dim]] == a, c(oth, "estimate", "effect_size")]; B <- r[r[[dim]] == b, c(oth, "estimate", "effect_size")]
  m <- merge(A, B, by = oth, suffixes = c("_a", "_b"))
  d <- m$estimate_b - m$estimate_a
  cat(sprintf("%s %s -> %s: pairs %d, |diff| min %.3g max %.3g mean %.3g; ratio est b/a range %.5f..%.5f; ratio effect_size b/a range %.5f..%.5f\n",
              dim, a, b, nrow(m), min(abs(d)), max(abs(d)), mean(abs(d)),
              min(m$estimate_b / m$estimate_a), max(m$estimate_b / m$estimate_a),
              min(m$effect_size_b / m$effect_size_a), max(m$effect_size_b / m$effect_size_a)))
}
paired("a02", "orig_no_context", "alt_country_mean")
paired("d06", "orig_full", "alt_no_governance")
paired("a01", "orig_three_items", "alt_two_items")
paired("d04", "orig_vdem2020", "alt_vdem_fieldwork")
paired("d04", "orig_vdem2020", "alt_vdem_libdem2020")
paired("d02", "orig_mi", "alt_complete_case")

# Standardized scale: mean |change| in effect_size by dimension
pairedES <- function(dim, a, b) {
  oth <- setdiff(dims, dim)
  m <- merge(r[r[[dim]] == a, c(oth, "effect_size")], r[r[[dim]] == b, c(oth, "effect_size")], by = oth, suffixes = c("_a", "_b"))
  d <- abs(m$effect_size_b - m$effect_size_a)
  cat(sprintf("effect_size %s %s -> %s: mean |diff| %.5f max %.5f\n", dim, a, b, mean(d), max(d)))
}
pairedES("a01", "orig_three_items", "alt_two_items")
pairedES("d04", "orig_vdem2020", "alt_vdem_fieldwork")
pairedES("d04", "orig_vdem2020", "alt_vdem_libdem2020")
pairedES("d02", "orig_mi", "alt_complete_case")
cat("effect_size range:", range(r$effect_size), "\n")
