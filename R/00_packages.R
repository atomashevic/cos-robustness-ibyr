# Install missing packages. Run once from the repository root: source("R/00_packages.R")
#
# Two libraries are involved:
# - the user library (R_LIBS_USER) gets every package below that is missing;
# - the project library Rlib/ holds only lme4 1.1.35.1, the pinned version
#   for model runs (see check_environment() in R/utils.R). .Rprofile puts
#   Rlib/ first on the library path.
# Presence and versions are read from package DESCRIPTION files, without
# loading any namespace, so an lme4 already loaded from another library
# cannot mask a missing pin.

pkgs <- c(
  "yaml",        # config files
  "haven",       # reading the Joint EVS/WVS Stata or SPSS file
  "readr",       # CSV input and output
  "dplyr",       # data preparation
  "tidyr",       # reshaping (R/tidy_worldbank.R)
  "readxl",      # WGI and classification workbooks (R/tidy_worldbank.R)
  "jsonlite",    # WDI API response (R/fetch_wdi.R)
  "countrycode", # matching country codes across sources
  "lavaan",      # CFA scoring of the attitudes scale
  "mice",        # multiple imputation
  "future",      # parallel backend for mice::futuremice() (R/05_impute.R)
  "furrr",       # used by mice::futuremice()
  "parallelly",  # core count check in R/05_impute.R
  "lme4"         # from CRAN to bring in its dependencies; model runs use the pin in Rlib/
)

rlib <- normalizePath("Rlib", mustWork = FALSE)
user_lib <- Sys.getenv("R_LIBS_USER")
dir.create(user_lib, recursive = TRUE, showWarnings = FALSE)
installed_in <- function(p, libs) nzchar(system.file(package = p, lib.loc = libs))
other_libs <- setdiff(normalizePath(.libPaths(), mustWork = FALSE), rlib)

missing <- pkgs[!vapply(pkgs, installed_in, logical(1), libs = other_libs)]
if (length(missing)) install.packages(missing, lib = user_lib)

# lme4 1.1.35.1 into Rlib/. Source tarball from the CRAN archive,
# sha256 e4a411396f68bf93751dfd01c8cd431e2d4658340186c47d164ebb2b840afb5b.
dir.create("Rlib", showWarnings = FALSE)
pin_version <- suppressWarnings(utils::packageDescription("lme4", lib.loc = "Rlib", fields = "Version"))
if (is.na(pin_version) || package_version(pin_version) != package_version("1.1.35.1")) {
  tf <- file.path(tempdir(), "lme4_1.1-35.1.tar.gz")
  utils::download.file("https://cran.r-project.org/src/contrib/Archive/lme4/lme4_1.1-35.1.tar.gz", tf, mode = "wb")
  install.packages(tf, lib = "Rlib", repos = NULL, type = "source")
}

cat("R", R.version$major, ".", R.version$minor, "\n", sep = "")
for (p in pkgs) cat(sprintf("%-12s %s\n", p, utils::packageDescription(p, lib.loc = other_libs, fields = "Version")))
cat(sprintf("%-12s %s (Rlib/, used for model runs)\n", "lme4",
            utils::packageDescription("lme4", lib.loc = "Rlib", fields = "Version")))
