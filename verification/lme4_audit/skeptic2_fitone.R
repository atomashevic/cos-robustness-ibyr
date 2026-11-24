source("R/06_fit_spec.R")
set.seed(7); G <- 78; n <- 120
d <- data.frame(country = factor(rep(sprintf("C%02d", 1:G), each = n)))
d$democracy <- runif(G)[d$country]; d$att_cwc <- rnorm(nrow(d)); d$att_cwc <- d$att_cwc - ave(d$att_cwc, d$country)
for (v in c("sex","marital_status","employment")) d[[v]] <- factor(sample(1:3, nrow(d), TRUE))
d$age <- rnorm(nrow(d)); d$education <- rnorm(nrow(d))
d$gdp_pc_10k <- runif(G)[d$country]; d$income_group <- factor(sample(1:3,G,TRUE))[d$country]; d$region <- factor(sample(1:4,G,TRUE))[d$country]
d$life_satisfaction <- 6 + rnorm(G,0,.5)[d$country] + (0.1 + rnorm(G,0,.2)[d$country] - .3*d$democracy)*d$att_cwc + rnorm(nrow(d))
spec <- list(d06 = "alt_reduced", a02 = "orig_cwc_only")
print(spec_formula(spec))
r1 <- fit_one(d, spec, list(optimizer="bobyqa"))
op <- options(lme4.doublevert.default = "diag_special"); r2 <- fit_one(d, spec, list(optimizer="bobyqa")); options(op)
str(r1); str(r2); cat("identical results:", isTRUE(all.equal(r1, r2)), "\n")
print(all.equal(r1, r2)); cat(sprintf("%.12g %.12g\n", r1$estimate, r2$estimate)); cat(sprintf("%.12g %.12g\n", r1$std_error, r2$std_error))
