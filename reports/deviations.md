# Deviations from the registered plan

Empty until registration. After the plan is registered on OSF, log every change to `config/specifications.yaml` or `R/06_fit_spec.R` here: date, what changed, why, and which specifications it affects.

| Date | Change | Reason | Specifications affected |
| --- | --- | --- | --- |
| 2026-11-16 | `config/specifications.yaml`: set `registration.registered` to `true` and `registration.osf_url` to https://osf.io/ma4g3/. No decision, option, setting or seed changed. | Records that the plan was registered on OSF on 2026-11-09 (registered commit `5cb7ddf`), which unblocks the run scripts. Not a deviation from the analysis plan. | None |
| 2026-11-23 | None to `config/specifications.yaml`. The registered text of d04 (`alt_vdem_fieldwork` description and `matching`) names the fieldwork-year variable `S020`. ZA7505 v2.0.0 has no `S020`; its survey-year variable is `year` ("Year survey", codebook p. 16), which `config/variables.yaml` now maps. The registered option is implemented with `year`. | Naming only: the registered variable name does not exist in the registered data file, and `year` is the file's survey-year variable. Observed in v2.0.0: `year` runs from 2017 to 2020 and no sample has fieldwork ending in 2021 (`fw_end`), so the registered rule that 2021 interviews keep the 2020 score applies to no respondent. For 21,292 rows fieldwork ended in the calendar year after `year`, and for 2,226 rows with `year` 2020 it ended in 2019. | Every specification with d04 = `alt_vdem_fieldwork` |
