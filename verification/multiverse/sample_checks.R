# Which countries leave each sample (aggregates only). Run from repo root.
source(file.path(dirname(sub("--file=", "", grep("--file=", commandArgs(FALSE), value = TRUE))), "refit_common.R"))
all_c <- levels(ana$country)
for (sp in list(list(d04="orig_vdem2020", a01="orig_three_items", a02="orig_no_context", d06="orig_full"),
                list(d04="orig_vdem2020", a01="alt_two_items",   a02="orig_no_context", d06="alt_no_governance"))) {
  d0 <- ana; d0$gdp10k <- d0$gdp_pc_ppp / 1e4
  keep <- stats::complete.cases(d0[, c(dem_col(sp$d04), country_ctrl(sp$d06))])
  cat(sp$d06, "country filter only: rows", sum(keep), " countries", length(unique(ana$country[keep])),
      " dropped:", paste(setdiff(all_c, unique(as.character(ana$country[keep]))), collapse = ","), "\n")
  for (cc in TRUE) {
    fr <- build_frame(ana, sp, cc = cc)
    cat(sp$a01, sp$d06, "cc =", cc, ": rows", nrow(fr), " countries", nlevels(fr$country),
        " dropped:", paste(setdiff(all_c, levels(fr$country)), collapse = ","), "\n")
  }
}
cat("carried-forward fieldwork rows:", sum(ana$vdem_carried_forward), " countries:", length(unique(ana$country[ana$vdem_carried_forward])), "\n")
cat("countries with >1 fieldwork democracy value:", sum(tapply(ana$dem_vdem_fieldwork, ana$country, function(x) length(unique(x))) > 1), "\n")
