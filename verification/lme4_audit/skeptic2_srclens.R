source("R/06_fit_spec.R")
set.seed(42)
n_c <- 78; n_i <- 1690
cc <- data.frame(country=factor(sprintf("K%02d",1:n_c)), democracy=runif(n_c,.1,.9),
  gdp_pc_10k=exp(rnorm(n_c,9.5,.8))/1e4, income_group=factor(sample(c("L","LM","UM","H"),n_c,TRUE)),
  region=factor(sample(c("A","B","C","D"),n_c,TRUE)), u0=rnorm(n_c,0,.4), u1=rnorm(n_c,0,.15))
d <- cc[rep(1:n_c,each=n_i),]
d$att_cwc <- rnorm(nrow(d)); d$sex<-factor(sample(1:2,nrow(d),TRUE)); d$age<-runif(nrow(d),18,85)
d$education<-factor(sample(0:2,nrow(d),TRUE)); d$marital_status<-factor(sample(1:4,nrow(d),TRUE)); d$employment<-factor(sample(1:5,nrow(d),TRUE))
d$life_satisfaction <- 6+d$u0+(0.1+d$u1)*d$att_cwc+0.5*d$democracy-0.25*d$att_cwc*d$democracy+rnorm(nrow(d),0,2)
fml <- spec_formula(list(d06="orig_reduced", a02="orig_cwc"))
cap <- function(ctrl){ w<-character(0); f<-withCallingHandlers(lmer(fml,data=d,REML=FALSE,control=ctrl),
  warning=function(x){w<<-c(w,conditionMessage(x));invokeRestart("muffleWarning")},
  message=function(m) if(is_singular_notice(conditionMessage(m))) invokeRestart("muffleMessage"))
  cat("nobs",nobs(f)," npar",length(getME(f,"theta"))," opt",f@optinfo$conv$opt," msg:",f@optinfo$message," feval",f@optinfo$feval,"\n")
  cat(" conv$lme4 NULL?",is.null(f@optinfo$conv$lme4)," derivs NULL?",is.null(f@optinfo$derivs)," singular",isSingular(f),"\n")
  cat(" theta",getME(f,"theta")," dev",deviance(f)," b",fixef(f)[FOCAL_TERM],"\n warns:");print(w)
  cat(" conv$lme4 msgs:");print(f@optinfo$conv$lme4$messages)
  cat(" convergence_failure:");print(convergence_failure(f,w)); invisible(f)}
cat("== default (as 06)\n"); f0<-cap(lmerControl(optimizer="bobyqa"))
cat("== loose rhobeg .5 rhoend .2\n"); f1<-cap(lmerControl(optimizer="bobyqa",optCtrl=list(rhobeg=.5,rhoend=.2)))
cat("deviance gap:",deviance(f1)-deviance(f0),"\n")
cat("== loose + nobsmax 1e7\n"); f2<-cap(lmerControl(optimizer="bobyqa",optCtrl=list(rhobeg=.5,rhoend=.2),check.conv.nobsmax=1e7))
cat("== maxfun 10\n"); f3<-cap(lmerControl(optimizer="bobyqa",optCtrl=list(maxfun=10)))
cat("== fit_one default\n"); r<-fit_one(d, list(d06="orig_reduced",a02="orig_cwc"), list(optimizer="bobyqa")); str(r[c("ok","n_obs","n_groups","singular","warnings")])
