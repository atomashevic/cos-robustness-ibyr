# SOURCE-lens audit 3: autoscale path and SE check (synthetic data only)
source("R/06_fit_spec.R")
source("/tmp/claude-1000/-home-aleksandar--claude-spares-spare-atuyRT/03675958-a2cc-40fa-8f5c-f2aad58a6c9a/scratchpad/lme4_audit/src_lens_mk.R")
ns <- asNamespace("lme4")
hits <- Filter(function(nm) { f <- get(nm, ns); is.function(f) && any(grepl("autoscale", deparse(f))) }, ls(ns, all.names = TRUE))
cat("lme4 functions mentioning autoscale:", hits, "\n")
for (nm in hits) { cat("-----", nm, "\n"); x <- deparse(get(nm, ns)); i <- grep("autoscale", x); for (k in i) cat(x[max(1, k - 2):min(length(x), k + 3)], sep = "\n"); }
cat("fixef.merMod / vcov.merMod mention scale attrs:\n")
for (nm in c("fixef.merMod", "vcov.merMod")) if (exists(nm, ns)) { x <- deparse(get(nm, ns)); cat(nm, ":", any(grepl("autoscale|scaled:center|scaled:scale", x)), "\n") }

spec <- list(d06 = "orig_reduced", a02 = "orig_cwc")
big <- mk()
f1 <- fit_one(big, spec, list(optimizer = "bobyqa"))
fit <- lme4::lmer(spec_formula(spec), data = big, REML = FALSE, control = lme4::lmerControl(optimizer = "bobyqa"))
cat("fit_one se:", f1$std_error, " summary SE:", coef(summary(fit))[FOCAL_TERM, "Std. Error"],
    " identical b:", identical(f1$estimate, unname(fixef(fit)[FOCAL_TERM])), "\n")
cat("control autoscale stored:", deparse(fit@optinfo$control$autoscale), "| model frame has scaled attrs:",
    any(vapply(fit@frame, function(v) !is.null(attr(v, "scaled:center")), logical(1))), "\n")
cat("REML flag:", isREML(fit), " deviance == -2logLik:", isTRUE(all.equal(deviance(fit), -2 * as.numeric(logLik(fit)))), "\n")
