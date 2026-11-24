source("R/06_fit_spec.R")
source("/tmp/claude-1000/-home-aleksandar--claude-spares-spare-atuyRT/03675958-a2cc-40fa-8f5c-f2aad58a6c9a/scratchpad/lme4_audit/src_lens_mk.R")
spec <- list(d06 = "orig_reduced", a02 = "orig_cwc"); fml <- spec_formula(spec)
big <- mk(seed = 7)
cat("nrow", nrow(big), "\n")
cap <- function(ctrl) { w <- character(0)
  f <- withCallingHandlers(lmer(fml, data = big, REML = FALSE, control = ctrl),
    warning = function(x) { w <<- c(w, conditionMessage(x)); invokeRestart("muffleWarning") },
    message = function(m) invokeRestart("muffleMessage"))
  cat("opt", f@optinfo$conv$opt, "| msg", f@optinfo$message, "| feval", f@optinfo$feval,
      "| lme4 NULL", is.null(f@optinfo$conv$lme4), "| derivs NULL", is.null(f@optinfo$derivs),
      "| theta", round(getME(f,"theta"),4), "| dev", round(deviance(f),2), "| sing", isSingular(f), "\n")
  cat(" warns:", w, "\n convergence_failure:", convergence_failure(f, w), "(len", length(convergence_failure(f,w)), ")\n")
  f }
f0 <- cap(lmerControl(optimizer = "bobyqa"))
f1 <- cap(lmerControl(optimizer = "bobyqa", optCtrl = list(rhobeg = 0.5, rhoend = 0.2)))
f2 <- cap(lmerControl(optimizer = "bobyqa", optCtrl = list(rhobeg = 0.5, rhoend = 0.2), check.conv.nobsmax = 1e7))
cat("focal b default", fixef(f0)[FOCAL_TERM], "loose", fixef(f1)[FOCAL_TERM], "\n")
# small N: derivs computed by default?
sm <- big[big$country %in% levels(big$country)[1:78][1:78] & ave(seq_len(nrow(big)), big$country, FUN=seq_along) <= 100, ]
cat("small nrow", nrow(sm), "\n")
fs <- lmer(fml, data = sm, REML = FALSE, control = lmerControl(optimizer = "bobyqa"))
cat("small: derivs NULL", is.null(fs@optinfo$derivs), " lme4 conv:"); str(fs@optinfo$conv$lme4)
