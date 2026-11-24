source("R/06_fit_spec.R")
set.seed(42)
mk <- function(n_c=78, n_i=1700, u1sd=0.15) {
  cn <- data.frame(country=factor(sprintf("C%02d",1:n_c)), democracy=runif(n_c,.1,.9),
    gdp_pc_10k=exp(rnorm(n_c,0,.5)), gov_effectiveness=rnorm(n_c), pol_stability=rnorm(n_c),
    control_corruption=rnorm(n_c), income_group=factor(sample(c("L","LM","UM","H"),n_c,TRUE)),
    region=factor(sample(c("A","B","C","D"),n_c,TRUE)), u0=rnorm(n_c,0,.4), u1=rnorm(n_c,0,u1sd))
  d <- cn[rep(1:n_c, each=n_i),]; N <- nrow(d)
  d$att_cwc <- rnorm(N); d$att_cmean <- ave(d$att_cwc, d$country)
  d$sex <- factor(sample(1:2,N,TRUE)); d$age <- runif(N,18,85)/10
  d$education <- factor(sample(0:2,N,TRUE)); d$marital_status <- factor(sample(1:4,N,TRUE))
  d$employment <- factor(sample(1:5,N,TRUE))
  d$life_satisfaction <- 6 + d$u0 + (0.1+d$u1)*d$att_cwc + .5*d$democracy - .25*d$att_cwc*d$democracy + rnorm(N,0,2)
  d
}
spec <- list(d06="orig_full", a02="orig_none")
fml <- spec_formula(spec)
fitw <- function(dat, ctrl) { w <- character(0)
  f <- withCallingHandlers(lmer(fml, data=dat, REML=FALSE, control=ctrl),
    warning=function(x){w<<-c(w,conditionMessage(x)); invokeRestart("muffleWarning")},
    message=function(m) if (is_singular_notice(conditionMessage(m))) invokeRestart("muffleMessage"))
  list(f=f,w=w) }
show <- function(lab, r) { f <- r$f; cat("\n==", lab, "nobs", nobs(f), "\n opt code:", f@optinfo$conv$opt,
  "| conv$lme4 NULL:", is.null(f@optinfo$conv$lme4), "| derivs NULL:", is.null(f@optinfo$derivs),
  "| singular:", isSingular(f), "\n conv$lme4 msgs:", paste(f@optinfo$conv$lme4$messages, collapse=" || "),
  "\n convergence_failure():", paste(convergence_failure(f, r$w), collapse=" || "), "\n") }
big <- mk()
show("big default", fitw(big, lmerControl(optimizer="bobyqa")))
show("big maxfun=20", fitw(big, lmerControl(optimizer="bobyqa", optCtrl=list(maxfun=20))))
bigs <- mk(u1sd=0); bigs$life_satisfaction <- bigs$life_satisfaction  # no slope variance -> singular likely
show("big u1sd=0 (singular?)", fitw(bigs, lmerControl(optimizer="bobyqa")))
small <- mk(n_i=100)
show("small n=7800 default", fitw(small, lmerControl(optimizer="bobyqa")))
show("small n=7800 maxfun=20", fitw(small, lmerControl(optimizer="bobyqa", optCtrl=list(maxfun=20))))
show("small, grad tol 1e-12", fitw(small, lmerControl(optimizer="bobyqa", check.conv.grad=.makeCC("warning", tol=1e-12, relTol=NULL))))
show("big, grad tol 1e-12", fitw(big, lmerControl(optimizer="bobyqa", check.conv.grad=.makeCC("warning", tol=1e-12, relTol=NULL))))
