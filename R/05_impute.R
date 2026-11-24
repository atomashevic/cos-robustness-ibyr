# Multiple imputation of individual-level analysis variables.
# Input:  data/derived/analytic.rds
# Output: data/derived/imputations.rds (a mids object)
#
# Baseline reading (article reports only "multiple imputations"): mice default
# methods (pmm for numeric, logreg for binary, polyreg for nominal factors),
# m from config, country indicators as a predictor so imputations respect
# clustering. Country-level variables are not imputed; they are attached after
# imputation (R/06_fit_spec.R), and a country missing one that a specification
# uses is dropped from it (preregistration d01). GDP per capita is missing for
# Taiwan, so Taiwan is dropped from every specification.
# No models of the outcome are fitted here.
#
# Runs in parallel with mice::futuremice(): the m imputations are split over
# n_core worker processes, each with its own L'Ecuyer random-number stream
# derived from settings.seed (passed as parallelseed). The imputations are
# reproducible for a given seed AND n_core; changing n_core changes them.
# One step (one iteration of one imputation) took about 9.5 minutes on one
# laptop core and about 7.3 minutes per worker on a 48-thread server, where
# the full run (n_core = m = 20, 10 steps of wall time) took 1 h 13 min.
# Run with OMP_NUM_THREADS=1 and OPENBLAS_NUM_THREADS=1 so workers do not
# oversubscribe the cores.

source("R/utils.R")
suppressPackageStartupMessages(library(mice))

n_core <- 20L   # fixed: the imputations depend on it (see above)

specs    <- read_specs()
settings <- specs$settings
analytic <- readRDS(file.path(paths$derived, "analytic.rds"))

imp_vars <- c("life_satisfaction", "regime_strong_leader", "regime_experts", "regime_army",
              "sex", "age", "education", "marital_status", "employment", "country")
# Plain data.frame: on a tibble, make.method() does not recognise factor
# columns and returns pmm for them instead of logreg/polyreg.
dat <- as.data.frame(analytic[, imp_vars])

meth <- make.method(dat)
meth["country"] <- ""                 # predictor only, never imputed
pred <- make.predictorMatrix(dat)
cat("Methods:\n"); print(meth)

# futuremice() silently lowers n.core to min(available - 1, m); stop instead,
# because a different core count gives different imputations.
m <- settings$n_imputations
available <- parallelly::availableCores(logical = TRUE)
if (min(available - 1, m) < n_core) {
  stop(sprintf("Need %d worker cores (m = %d); only %d available minus one.", n_core, m, available),
       call. = FALSE)
}

cat(sprintf("futuremice: m = %d, maxit = %d, n.core = %d, parallelseed = %d; start %s\n",
            m, settings$imputation_maxit %||% 10, n_core, settings$seed, format(Sys.time())))
imp <- futuremice(dat, m = m, parallelseed = settings$seed, n.core = n_core,
                  future.plan = "multisession",
                  maxit = settings$imputation_maxit %||% 10,
                  method = meth, predictorMatrix = pred)
cat("End", format(Sys.time()), "\n")

saveRDS(imp, file.path(paths$derived, "imputations.rds"))
cat("Methods used:\n"); print(imp$method)
cat("m =", imp$m, " iterations =", imp$iteration, "\n")
cat("Logged events:", if (is.null(imp$loggedEvents)) 0 else nrow(imp$loggedEvents), "\n")
if (!is.null(imp$loggedEvents)) print(unique(imp$loggedEvents[, c("dep", "meth", "out")]))
cat("Session:\n"); print(sessionInfo()[c("R.version")]$R.version$version.string)
for (p in c("mice", "nnet", "Rcpp", "future", "furrr")) cat(p, as.character(packageVersion(p)), "\n")
