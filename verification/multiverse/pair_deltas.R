# Pairwise focal-estimate changes per dimension, from results/multiverse_results.csv. Run from repo root.
source("R/utils.R"); check_environment()
r <- utils::read.csv("results/multiverse_results.csv")
dims <- c("d04", "a01", "a02", "d06", "d02")
cat(sprintf("rows=%d converged=%d all negative=%s all CI<0=%s est range [%.4f, %.4f] p range [%.4f, %.4f]\n",
    nrow(r), sum(r$converged), all(r$estimate < 0), all(r$ci_upper < 0), min(r$estimate), max(r$estimate), min(r$p_value), max(r$p_value)))
for (d in dims) {
  others <- setdiff(dims, d); key <- do.call(paste, r[others])
  dd <- unlist(lapply(split(r, key), function(s) { e <- s$estimate[order(!startsWith(s[[d]], "orig_"))]; e[-1] - e[1] }))
  cat(sprintf("%s: pairs=%d  max|delta|=%.3e  min|delta|=%.3e  median|delta|=%.3e\n", d, length(dd), max(abs(dd)), min(abs(dd)), median(abs(dd))))
}
