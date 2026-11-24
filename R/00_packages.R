# Install missing packages. Run once: source("R/00_packages.R")

pkgs <- c(
  "yaml",        # config files
  "haven",       # reading the Joint EVS/WVS Stata or SPSS file
  "readr",       # CSV input and output
  "dplyr",       # data preparation
  "countrycode", # matching country codes across sources
  "lavaan",      # CFA scoring of the attitudes scale
  "mice",        # multiple imputation
  "lme4"         # linear mixed models
)

missing <- pkgs[!vapply(pkgs, requireNamespace, logical(1), quietly = TRUE)]
if (length(missing)) install.packages(missing)

# lme4 for the model runs is pinned to 1.1.35.1 in the project library Rlib/
# (see check_environment() in R/utils.R). Source tarball from the CRAN archive,
# sha256 e4a411396f68bf93751dfd01c8cd431e2d4658340186c47d164ebb2b840afb5b.
dir.create("Rlib", showWarnings = FALSE)
if (!requireNamespace("lme4", lib.loc = "Rlib", quietly = TRUE) ||
    as.character(utils::packageVersion("lme4", lib.loc = "Rlib")) != "1.1.35.1") {
  tf <- file.path(tempdir(), "lme4_1.1-35.1.tar.gz")
  utils::download.file("https://cran.r-project.org/src/contrib/Archive/lme4/lme4_1.1-35.1.tar.gz", tf, mode = "wb")
  install.packages(tf, lib = "Rlib", repos = NULL, type = "source")
}

cat("R", R.version$major, ".", R.version$minor, "\n", sep = "")
for (p in pkgs) cat(sprintf("%-12s %s\n", p, as.character(utils::packageVersion(p))))
