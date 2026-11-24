# Checks the fitting code on simulated data with a known interaction.
# Uses no real data, so it is allowed before registration.
# Rscript tests/test_fit_spec_simulated.R   (about 1 to 2 minutes)


set.seed(1)
n_c <- 60; n_i <- 300; true_b <- -0.25

countries <- data.frame(
  country = factor(sprintf("C%02d", seq_len(n_c))),
  dem_vdem2020 = runif(n_c, 0.1, 0.9)
)
countries$dem_vdem_fieldwork <- pmin(1, pmax(0, countries$dem_vdem2020 + rnorm(n_c, 0, 0.03)))
countries$dem_vdem_libdem2020 <- pmin(1, pmax(0, countries$dem_vdem2020 - 0.1 + rnorm(n_c, 0, 0.05)))
countries$gdp_pc_ppp <- exp(rnorm(n_c, 9.5, 0.8))
countries$gov_effectiveness  <- rnorm(n_c)
countries$pol_stability      <- rnorm(n_c)
countries$control_corruption <- rnorm(n_c)
countries$income_group <- factor(sample(c("L", "LM", "UM", "H"), n_c, TRUE))
countries$region       <- factor(sample(c("ECA", "LAC", "SA", "EAP"), n_c, TRUE))
countries$u0 <- rnorm(n_c, 0, 0.4); countries$u1 <- rnorm(n_c, 0, 0.15)
countries$att_mean <- rnorm(n_c, 0, 0.3)

d <- countries[rep(seq_len(n_c), each = n_i), ]
f <- d$att_mean + rnorm(nrow(d))                         # latent attitudes
item <- function(l) as.numeric(cut(l * f + rnorm(nrow(d), 0, 0.8), c(-Inf, -0.8, 0, 0.8, Inf)))
d$regime_strong_leader <- item(0.8); d$regime_experts <- item(0.5); d$regime_army <- item(0.8)
d$sex <- factor(sample(1:2, nrow(d), TRUE)); d$age <- round(runif(nrow(d), 18, 85))
d$education <- factor(sample(0:2, nrow(d), TRUE)); d$marital_status <- factor(sample(1:4, nrow(d), TRUE))
d$employment <- factor(sample(1:5, nrow(d), TRUE))
fw <- f - d$att_mean
d$life_satisfaction <- 6 + d$u0 + (0.1 + d$u1) * fw + 0.5 * d$dem_vdem2020 +
  true_b * fw * d$dem_vdem2020 + rnorm(nrow(d), 0, 2)
d <- d[, setdiff(names(d), c("u0", "u1", "att_mean"))]
