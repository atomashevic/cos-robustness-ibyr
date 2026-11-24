# Convert the downloaded World Bank files into the long CSVs that
# R/03_prepare_country.R reads. The original downloads stay untouched.
# Inputs (data/external/worldbank/, see docs/data_sources.md):
#   wgidataset-2022-1-.xlsx  WGI 2022 release (data 1996 to 2021)
#   OGHIST.xlsx              historical income classifications by fiscal year
#   CLASS.xlsx               current classification, used for region
# Outputs:
#   wgi.csv                  iso3, year, GE.EST, PV.EST, CC.EST (2017 to 2021)
#   wb_classification.csv    iso3, income_group (FY22, data for calendar year 2020), region
# Run from the repository root: Rscript R/tidy_worldbank.R

source("R/utils.R")
suppressPackageStartupMessages({
  library(readxl)
  library(dplyr)
  library(tidyr)
  library(readr)
})

wb_dir <- file.path(paths$external, "worldbank")
years <- 2017:2021

# WGI: one sheet per indicator. Row 14 holds the year, row 15 the statistic,
# data start at row 16; columns 1 and 2 are country name and code.
read_wgi_estimates <- function(sheet, name) {
  x <- suppressMessages(read_excel(file.path(wb_dir, "wgidataset-2022-1-.xlsx"),
                                   sheet = sheet, col_names = FALSE, col_types = "text"))
  yr <- as.integer(unlist(x[14, ]))
  stat <- unlist(x[15, ])
  keep <- which(stat == "Estimate" & yr %in% years)
  stopifnot(length(keep) == length(years))
  body <- x[-(1:15), c(2, keep)]
  names(body) <- c("iso3", yr[keep])
  body |>
    pivot_longer(-iso3, names_to = "year", values_to = name) |>
    mutate(year = as.integer(year),
           !!name := suppressWarnings(as.numeric(na_if(.data[[name]], "#N/A"))))
}
wgi <- read_wgi_estimates("GovernmentEffectiveness", "GE.EST") |>
  full_join(read_wgi_estimates("Political StabilityNoViolence", "PV.EST"), by = c("iso3", "year")) |>
  full_join(read_wgi_estimates("ControlofCorruption", "CC.EST"), by = c("iso3", "year")) |>
  arrange(iso3, year)
# The WGI file keeps legacy World Bank codes for six economies; recode them to
# the ISO3 codes used by V-Dem and CLASS.xlsx so the joins in R/03 match.
wgi_legacy <- c(ADO = "AND", KSV = "XKX", ROM = "ROU", TMP = "TLS", WBG = "PSE", ZAR = "COD")
wgi <- wgi |> mutate(iso3 = coalesce(unname(wgi_legacy[iso3]), iso3))
stopifnot(!any(names(wgi_legacy) %in% wgi$iso3), !anyDuplicated(wgi[, c("iso3", "year")]))
write_csv(wgi, file.path(wb_dir, "wgi.csv"))

# Income group: OGHIST sheet "Country Analytical History". Row 5 holds the
# fiscal year, row 6 the calendar year of the GNI data; FY22 uses 2020 data.
o <- suppressMessages(read_excel(file.path(wb_dir, "OGHIST.xlsx"),
                                 sheet = "Country Analytical History", col_names = FALSE, col_types = "text"))
fy_col <- which(unlist(o[5, ]) == "FY22")
stopifnot(length(fy_col) == 1, unlist(o[6, fy_col]) == "2020")
income_labels <- c(L = "Low income", LM = "Lower middle income", UM = "Upper middle income", H = "High income")
income <- o[-(1:11), c(1, fy_col)] |>
  setNames(c("iso3", "code")) |>
  filter(!is.na(iso3), nchar(iso3) == 3) |>
  mutate(income_group = unname(income_labels[code])) |>
  select(iso3, income_group)

# Region: current CLASS.xlsx, economies only (aggregates have no region).
region <- read_excel(file.path(wb_dir, "CLASS.xlsx"), sheet = "List of economies") |>
  filter(!is.na(Region)) |>
  transmute(iso3 = Code, region = Region)

classes <- full_join(income, region, by = "iso3") |> arrange(iso3)
write_csv(classes, file.path(wb_dir, "wb_classification.csv"))

cat(sprintf("WGI: %d economies; 2020 rows with all three estimates: %d\n",
            length(unique(wgi$iso3)), sum(wgi$year == 2020 & complete.cases(wgi[, c("GE.EST", "PV.EST", "CC.EST")]))))
cat(sprintf("Classification: %d economies; FY22 income group missing for %d, region missing for %d\n",
            nrow(classes), sum(is.na(classes$income_group)), sum(is.na(classes$region))))
