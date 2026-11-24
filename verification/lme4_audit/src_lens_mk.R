mk <- function(n_c = 78, n_i = 1700, sd_u1 = 0.15, seed = 1) {
  set.seed(seed)
  cc <- data.frame(country = factor(sprintf("C%02d", seq_len(n_c))),
                   democracy = runif(n_c, .1, .9),
                   gdp_pc_10k = exp(rnorm(n_c, 9.5, .8)) / 1e4,
                   income_group = factor(sample(c("L","LM","UM","H"), n_c, TRUE)),
                   region = factor(sample(c("ECA","LAC","SA","EAP"), n_c, TRUE)),
                   u0 = rnorm(n_c, 0, .4), u1 = rnorm(n_c, 0, sd_u1))
  d <- cc[rep(seq_len(n_c), each = n_i), ]
  d$att_cwc <- rnorm(nrow(d))
  d$sex <- factor(sample(1:2, nrow(d), TRUE)); d$age <- round(runif(nrow(d), 18, 85))
  d$education <- factor(sample(0:2, nrow(d), TRUE)); d$marital_status <- factor(sample(1:4, nrow(d), TRUE))
  d$employment <- factor(sample(1:5, nrow(d), TRUE))
  d$life_satisfaction <- 6 + d$u0 + (0.1 + d$u1) * d$att_cwc + 0.5 * d$democracy -
    0.25 * d$att_cwc * d$democracy + rnorm(nrow(d), 0, 2)
  d
}
