# Download GDP per capita, PPP (NY.GDP.PCAP.PP.KD) for 2017 to 2021 from the
# World Bank WDI Database Archives (API source 57), release 2022 Sep (202209),
# the last WDI release before the article was received (28 November 2022).
# The archive labels the series "constant 2011 international $", but its values
# differ from the 2019 Dec release (2011 base) and follow the 2017 base that
# WDI adopted in 2020; see docs/data_sources.md.
# Output: data/external/worldbank/wdi_202209_raw.json (untouched API response)
#         data/external/worldbank/wdi_gdp_pc_ppp.csv (iso3, year, gdp_pc_ppp)
# Run from the repository root: Rscript R/fetch_wdi.R

source("R/utils.R")
suppressPackageStartupMessages({
  library(jsonlite)
  library(dplyr)
  library(readr)
})

out_dir <- file.path(paths$external, "worldbank")
ensure_dir(out_dir)

url <- paste0(
  "https://api.worldbank.org/v2/sources/57/country/all/series/NY.GDP.PCAP.PP.KD/",
  "time/YR2017;YR2018;YR2019;YR2020;YR2021/version/202209?format=json&per_page=20000"
)
raw_path <- file.path(out_dir, "wdi_202209_raw.json")
download.file(url, raw_path, quiet = TRUE, mode = "wb")

resp <- fromJSON(raw_path, simplifyVector = FALSE)
stopifnot(as.integer(resp$pages) == 1)
rows <- lapply(resp$source$data, function(d) {
  v <- setNames(vapply(d$variable, function(x) x$id, ""),
                vapply(d$variable, function(x) x$concept, ""))
  data.frame(iso3 = v[["Country"]], version = v[["Version"]], series = v[["Series"]],
             year = as.integer(sub("^YR", "", v[["Time"]])),
             gdp_pc_ppp = if (is.null(d$value)) NA_real_ else as.numeric(d$value))
})
gdp <- bind_rows(rows)
stopifnot(all(gdp$version == "202209"), all(gdp$series == "NY.GDP.PCAP.PP.KD"),
          nrow(gdp) == as.integer(resp$total))

gdp |> select(iso3, year, gdp_pc_ppp) |> arrange(iso3, year) |>
  write_csv(file.path(out_dir, "wdi_gdp_pc_ppp.csv"))
cat(sprintf("WDI 202209: %d rows, %d economies, %d missing values; 2020 non-missing: %d\n",
            nrow(gdp), length(unique(gdp$iso3)), sum(is.na(gdp$gdp_pc_ppp)),
            sum(gdp$year == 2020 & !is.na(gdp$gdp_pc_ppp))))
