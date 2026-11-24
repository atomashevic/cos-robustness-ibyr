# Compare reimplementation pooled numbers with results/baseline_comparison.csv (07 output, read only).
S <- "/tmp/claude-1000/-home-aleksandar--claude-spares-spare-atuyRT/03675958-a2cc-40fa-8f5c-f2aad58a6c9a/scratchpad/baseline_verify"
source("R/utils.R"); check_environment()
b07 <- read.csv("results/baseline_comparison.csv")
r07 <- setNames(b07$rebuilt, b07$quantity)
po  <- read.csv(file.path(S, "reimpl_pooled.csv"))
qs  <- c("estimate", "std_error", "p_value", "ci_lower", "ci_upper", "n_obs", "n_groups")
out <- do.call(rbind, lapply(seq_len(nrow(po)), function(j) data.frame(method = po$method[j], quantity = qs,
          reimpl = unlist(po[j, qs]), r07 = r07[qs], diff = unlist(po[j, qs]) - r07[qs], row.names = NULL)))
out$over_1e6 <- abs(out$diff) > 1e-6
print(out, digits = 15)
write.csv(out, file.path(S, "compare_to_07.csv"), row.names = FALSE)
# Barnard-Rubin with mice's dfcom = df.residual(fit) = 130581
s <- readRDS(file.path(S, "reimpl_summary.rds")); m <- 20; lam <- s$lambda; riv <- s$riv
dfold <- (m - 1) * (1 + 1/riv)^2
br <- function(dfcom) { dfobs <- (dfcom + 1)/(dfcom + 3) * dfcom * (1 - lam); 1/(1/dfold + 1/dfobs) }
cat(sprintf("hand BR df with dfcom 130581: %.7f ; with 130584: %.7f ; mice: %.7f\n", br(130581), br(130584),
            s$mice_pooled$df[s$mice_pooled$term == "att_cwc:democracy"]))
cat(sprintf("Rubin 1987 df hand: %.7f\n", dfold))
per <- s$per; cat("singular:", sum(per$singular), " opt_code nonzero:", sum(per$opt_code != 0),
                  " conv messages:", sum(nzchar(per$conv_messages)), "\n")
dr <- read.csv(file.path(S, "reimpl_per_imputation_DOUBLE_REVERSED.csv"))
cat("double-reversed vs fixed: max |b_fixed + b_dr| =", max(abs(per$estimate + dr$estimate)),
    " max |se diff| =", max(abs(per$std_error - dr$std_error)),
    " max |att_cwc + att_cwc_dr| =", max(abs(per$att_cwc - (-dr$att_cwc))),
    " max |democracy diff| =", max(abs(per$democracy - dr$democracy)),
    " max |loglik diff| =", max(abs(per$loglik - dr$loglik)), "\n")
print(summary(per[, c("loading_experts", "loading_army", "sd_int", "sd_slope", "sigma")]))
