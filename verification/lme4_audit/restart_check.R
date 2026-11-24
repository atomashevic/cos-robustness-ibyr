source("R/06_fit_spec.R")
source(file.path(Sys.getenv("S"), "gen.R"))   # synthetic data only (copied generator from tests/)
cat("lme4", as.character(packageVersion("lme4")), "\n")
grid <- build_spec_grid(read_specs())
spec <- as.list(grid[grid$spec_id == "IBYR_01", ]); spec$d02 <- "alt_complete_case"
dat <- prepare_spec_data(d, spec)

calls <- 0L; log <- list()
# Wrapper: call 1 returns a nonzero code with the slope theta pinned at its lower bound 0;
# later calls run real minqa::bobyqa and return its ierr (0 on a normal exit).
fake_opt <- function(fn, par, lower, upper, control, ...) {
  calls <<- calls + 1L
  if (calls == 1L) {
    r <- minqa::bobyqa(par, fn, lower = lower, upper = upper)
    p <- r$par; p[2] <- lower[2]
    out <- list(par = p, fval = fn(p), convergence = 1L, message = "forced first-call failure")
  } else {
    r <- minqa::bobyqa(par, fn, lower = lower, upper = upper)
    out <- list(par = r$par, fval = r$fval, convergence = r$ierr, message = r$msg)
  }
  log[[calls]] <<- list(start = par, end = out$par, code = out$convergence)
  out
}
res <- fit_one(dat, spec, list(optimizer = fake_opt))
cat("optimizer calls:", calls, "\n"); str(log)
cat("fit_one ok:", res$ok, "\nreason:", res$reason, "\n")

# Refit directly to inspect the final fit's conv$opt
calls <- 0L
fit <- withCallingHandlers(lmer(spec_formula(spec), data = dat, REML = FALSE,
          control = lmerControl(optimizer = fake_opt)),
          warning = function(w) { cat("WARNING:", conditionMessage(w), "\n"); invokeRestart("muffleWarning") })
cat("final conv$opt:", fit@optinfo$conv$opt, " theta:", getME(fit, "theta"), "\n")
cat("final lme4 messages:", unlist(fit@optinfo$conv$lme4$messages), "\n")
cat("convergence_failure(fit) without warnings:", length(convergence_failure(fit)), "\n")
cat("convergence_failure(fit, warns):", convergence_failure(fit, "convergence code 1 from optimizer: forced first-call failure"), "\n")
