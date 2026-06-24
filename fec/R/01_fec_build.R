## 01_fec_build.R -- raw FEC bulk files -> small, committed tidy extracts.
## Run from replication/fec/ .  Raw data location is configurable:
##   default      data-raw/fec/<cyc2>/itpas2.txt , cn.txt  + data-raw/fec/luckey.json
##   override     set environment variable FEC_DIR (e.g. to a scratch download dir)
## Get the raw files with data-raw/download-fec.R (they are ~400 MB, not committed).

source(file.path("R", "00_fec_functions.R"))
suppressPackageStartupMessages({
  library(dplyr); library(tidyr); library(readr); library(stringr)
  library(purrr); library(jsonlite)
})

fec_dir <- Sys.getenv("FEC_DIR", unset = "data-raw/fec")
dir.create("data", showWarnings = FALSE)

# The four committees. IDs verified: each reproduces its known recipient profile.
committees <- tribble(
  ~firm,       ~cmte_id,
  "Lockheed",  "C00303024",   # Lockheed Martin Corp Employees' PAC
  "Boeing",    "C00142711",   # The Boeing Company PAC
  "Anduril",   "C00763623",   # Anduril Industries, Inc. PAC
  "Palantir",  "C00498691"    # Employees of Palantir Technologies Inc. PAC
)
cycles <- c("2020" = "20", "2022" = "22", "2024" = "24")  # label -> bulk-file suffix

stopifnot_dir <- function(p) if (!file.exists(p))
  stop("Missing FEC file: ", p, "\n  Run data-raw/download-fec.R first, or set FEC_DIR.")

build_cycle <- function(cyc_label, cyc2) {
  pas_path <- file.path(fec_dir, cyc2, "itpas2.txt")
  cn_path  <- file.path(fec_dir, cyc2, "cn.txt")
  stopifnot_dir(pas_path); stopifnot_dir(cn_path)

  cn <- read_cn(cn_path) |> distinct(cand_id, .keep_all = TRUE)

  read_pas2(pas_path) |>
    filter(cmte_id %in% committees$cmte_id,
           transaction_tp %in% c("24K", "24Z"),   # direct contributions to candidates
           is.na(memo_cd) | memo_cd != "X",        # drop memo entries (avoid double-count)
           transaction_amt > 0) |>                 # positive only (refunds handled separately)
    left_join(committees, by = "cmte_id") |>
    group_by(firm, cmte_id, cand_id) |>
    summarise(amount = sum(transaction_amt), .groups = "drop") |>
    left_join(select(cn, cand_id, cand_name, cand_pty, cand_office, cand_ici),
              by = "cand_id") |>
    transmute(cycle = cyc_label, firm, cmte_id, cand_id,
              recipient_name = cand_name,
              party = cand_pty, party_bucket = party_bucket(cand_pty),
              office = cand_office, incumbency = cand_ici,
              amount)
}

pac <- imap_dfr(cycles, ~ build_cycle(.y, .x)) |>   # .y = label, .x = suffix
  arrange(factor(firm, c("Lockheed","Boeing","Anduril","Palantir")), cycle, desc(amount))
write_csv(pac, "data/pac_contributions.csv")
message("wrote data/pac_contributions.csv: ", nrow(pac), " rows")

## ---- Palmer Luckey personal giving (top-100 records, FEC Schedule A) --------
## Source: FEC OpenFEC API schedule_a, contributor_name = "palmer luckey".
## See data-raw/download-fec.R for the API call. luckey.json = frozen pull.
luckey_path <- file.path(fec_dir, "luckey.json")
if (file.exists(luckey_path)) {
  lj   <- fromJSON(luckey_path, simplifyVector = FALSE)
  recs <- if (!is.null(lj$results)) lj$results else lj

  luckey <- map_dfr(recs, function(r) tibble(
    cycle            = as.character(r$two_year_transaction_period %||% NA),
    contributor_name = r$contributor_name %||% NA_character_,
    committee_id     = r$committee_id %||% NA_character_,
    committee_name   = r$committee_name %||% NA_character_,
    candidate_id     = r$candidate_id %||% NA_character_,
    amount           = as.numeric(r$contribution_receipt_amount %||% NA)
  ))

  # Transparent, heuristic vehicle classification. The committee_name + amount
  # are retained so anyone can reclassify; this is not an authoritative FEC field.
  classify_vehicle <- function(name, cand_id) {
    n <- toupper(coalesce(name, ""))
    dplyr::case_when(
      !is.na(cand_id) & cand_id != ""                                   ~ "candidate",
      str_detect(n, "VICTORY|TAKE BACK THE HOUSE|PROTECT THE HOUSE|47 COMMITTEE|JOINT") ~ "joint fundraising",
      str_detect(n, "REPUBLICAN NATIONAL|NRCC|NRSC|\\bRNC\\b|DCCC|DSCC|\\bDNC\\b")       ~ "party committee",
      str_detect(n, "SAVING ARIZONA|CLUB FOR GROWTH ACTION|LINCOLN CLUB|ACTION$|IE COMMITTEE|SUPER") ~ "super PAC",
      str_detect(n, "WINRED|ACTBLUE")                                   ~ "conduit",
      TRUE                                                              ~ "other"
    )
  }
  luckey <- luckey |> mutate(vehicle = classify_vehicle(committee_name, candidate_id))
  write_csv(luckey, "data/luckey_contributions.csv")
  message("wrote data/luckey_contributions.csv: ", nrow(luckey), " rows; total $",
          format(round(sum(luckey$amount, na.rm = TRUE)), big.mark = ","))
} else {
  message("NOTE: ", luckey_path, " not found -- skipping Luckey extract. See data-raw/download-fec.R.")
}
