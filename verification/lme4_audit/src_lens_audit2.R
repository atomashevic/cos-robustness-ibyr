# SOURCE-lens audit (unique filename to avoid collisions with other agents' scratch files)
source("R/06_fit_spec.R")
source("/tmp/claude-1000/-home-aleksandar--claude-spares-spare-atuyRT/03675958-a2cc-40fa-8f5c-f2aad58a6c9a/scratchpad/lme4_audit/src_lens_mk.R")
spec <- list(d06 = "orig_reduced", a02 = "orig_cwc"); fml <- spec_formula(spec)
big <- mk()

cap <- function(expr) {
  warns <- character(0)
  fit <- withCallingHandlers(expr,
    warning = function(w) { warns <<- c(warns, conditionMessage(w)); invokeRestart("muffleWarning") },
    message = function(m) invokeRestart("muffleMessage"))
  list(fit = fit, warns = warns)
}
rep1 <- function(label, r) {
  f <- r$fit
  cat("\n=====", label, "\n conv$opt:", f@optinfo$conv$opt, " msg:", f@optinfo$message, " feval:", f@optinfo$feval, "\n")
  cat(" conv$lme4: "); str(f@optinfo$conv$lme4)
  cat(" warns: "); print(r$warns)
  cat(" convergence_failure: "); print(convergence_failure(f, r$warns))
  cat(" focal b:", fixef(f)[FOCAL_TERM], " theta:", getME(f, "theta"), " deviance:", deviance(f), "\n")
}

cat("curWarnings exists before:", exists("curWarnings", envir = globalenv()), "\n")
r <- cap(lme4::lmer(fml, data = big, REML = FALSE, control = lme4::lmerControl(optimizer = "bobyqa", optCtrl = list(maxfun = 10))))
rep1("maxfun=10 full warnings", r)
cat(" optinfo$warnings: "); str(r$fit@optinfo$warnings)
cat("curWarnings in globalenv after optwrap failure:", exists("curWarnings", envir = globalenv()), "\n")
if (exists("curWarnings", envir = globalenv())) str(get("curWarnings", envir = globalenv()))

r1 <- cap(lme4::lmer(fml, data = big, REML = FALSE, control = lme4::lmerControl(optimizer = "bobyqa", optCtrl = list(rhobeg = 0.5, rhoend = 0.2))))
rep1("loose rhoend=0.2, default nobsmax=1e4", r1)
r2 <- cap(lme4::lmer(fml, data = big, REML = FALSE, control = lme4::lmerControl(optimizer = "bobyqa", optCtrl = list(rhobeg = 0.5, rhoend = 0.2), check.conv.nobsmax = 1e7)))
rep1("loose rhoend=0.2, check.conv.nobsmax=1e7", r2)
t0 <- Sys.time()
r3 <- cap(lme4::lmer(fml, data = big, REML = FALSE, control = lme4::lmerControl(optimizer = "bobyqa", check.conv.nobsmax = 1e7)))
el <- format(Sys.time() - t0)
rep1(paste("default optimizer, check.conv.nobsmax=1e7; time", el), r3)
t0 <- Sys.time()
r4 <- cap(lme4::lmer(fml, data = big, REML = FALSE, control = lme4::lmerControl(optimizer = "bobyqa")))
rep1(paste("reference default; time", format(Sys.time() - t0)), r4)

cat("\nreCovs classes:\n"); print(sapply(attr(r4$fit, "reCovs"), function(o) class(o)[1]))
print(getMethod("isSingular", "Covariance.us"))
