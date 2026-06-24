## 00_fec_functions.R -- shared helpers for the FEC PAC replication
## FEC bulk files have NO header row, are pipe-delimited, and are NOT quoted
## (a stray " in a name will corrupt a naive read -- hence quote = "").

suppressPackageStartupMessages({
  library(readr); library(dplyr); library(stringr)
})

# Column layouts (FEC bulk data dictionaries: "pas2" and "cn")
PAS2_COLS <- c("cmte_id","amndt_ind","rpt_tp","transaction_pgi","image_num",
  "transaction_tp","entity_tp","name","city","state","zip_code","employer",
  "occupation","transaction_dt","transaction_amt","other_id","cand_id",
  "tran_id","file_num","memo_cd","memo_text","sub_id")

CN_COLS <- c("cand_id","cand_name","cand_pty","cand_election_yr","cand_office_st",
  "cand_office","cand_office_district","cand_ici","cand_status","cand_pcc",
  "cand_st1","cand_st2","cand_city","cand_st","cand_zip")

read_pas2 <- function(path) {
  read_delim(path, delim = "|", col_names = PAS2_COLS, quote = "",
             col_types = cols(.default = "c"), progress = FALSE) |>
    mutate(transaction_amt = suppressWarnings(as.numeric(transaction_amt)))
}

read_cn <- function(path) {
  read_delim(path, delim = "|", col_names = CN_COLS, quote = "",
             col_types = cols(.default = "c"), progress = FALSE)
}

# FEC party codes -> R / D / O (DFL = Minnesota Democratic-Farmer-Labor)
party_bucket <- function(pty) dplyr::case_when(
  pty == "REP"            ~ "R",
  pty %in% c("DEM","DFL") ~ "D",
  TRUE                    ~ "O"
)
