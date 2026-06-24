## download-fec.R -- fetch the raw FEC bulk files this analysis is built from.
## Writes into data-raw/fec/<cyc2>/ .  These files are large (~400 MB total)
## and are git-ignored; the committed analysis runs off the small extracts in
## ../data/ , which 01_fec_build.R regenerates from what this script downloads.

dest <- "data-raw/fec"
cycles <- c("2020" = "20", "2022" = "22", "2024" = "24")
base <- "https://www.fec.gov/files/bulk-downloads"

dir.create(dest, recursive = TRUE, showWarnings = FALSE)
options(timeout = 1200)

for (yr in names(cycles)) {
  c2 <- cycles[[yr]]
  od <- file.path(dest, c2); dir.create(od, showWarnings = FALSE)
  for (f in c(sprintf("pas2%s.zip", c2), sprintf("cn%s.zip", c2))) {
    url <- sprintf("%s/%s/%s", base, yr, f)
    zp  <- file.path(od, f)
    message("downloading ", url)
    download.file(url, zp, mode = "wb", quiet = TRUE)
    utils::unzip(zp, exdir = od)   # -> itpas2.txt  and  cn.txt
  }
}
message("Done. Raw files in ", dest, "/<cycle>/ . Now run R/01_fec_build.R")

## ---- Palmer Luckey individual contributions (OpenFEC API) ------------------
## The Luckey extract (data-raw/fec/luckey.json) comes from the OpenFEC API, not
## the bulk files. Reproduce with a (free) API key from https://api.data.gov :
##
##   key <- Sys.getenv("FEC_API_KEY")           # or "DEMO_KEY" (rate-limited)
##   url <- paste0("https://api.open.fec.gov/v1/schedule_a/",
##                 "?contributor_name=palmer+luckey&per_page=100",
##                 "&sort=-contribution_receipt_amount&two_year_transaction_period=2020",
##                 "&two_year_transaction_period=2022&two_year_transaction_period=2024",
##                 "&api_key=", key)
##   writeLines(readLines(url, warn = FALSE), "data-raw/fec/luckey.json")
##
## The committed pull is the top 100 records by amount (which capture all large
## gifts; the unseen tail are each <= $5,800). Frozen so results are stable.
