# Raw data provenance — FEC

Nothing in this folder is committed except the scripts; the raw inputs are large
and are regenerated on demand.

## Sources
- **Committee → candidate contributions** and **candidate master**: FEC bulk
  data, <https://www.fec.gov/data/browse-data/?tab=bulk-data>, cycles 2020 /
  2022 / 2024. Files used: `itpas2.txt` (from `pas2YY.zip`) and `cn.txt` (from
  `cnYY.zip`). Pipe-delimited, no header, unquoted.
- **Palmer Luckey individual contributions**: OpenFEC API `schedule_a`
  (`contributor_name = "palmer luckey"`), top 100 by amount across the three
  cycles. Frozen to `luckey.json`.

## The four PACs
| Firm | FEC committee ID |
|---|---|
| Lockheed Martin | C00303024 |
| Boeing | C00142711 |
| Anduril | C00763623 |
| Palantir | C00498691 |

## Reproduce
```r
setwd("replication/fec")
source("data-raw/download-fec.R")   # ~400 MB into data-raw/fec/<cycle>/
source("R/01_fec_build.R")          # -> ../data/pac_contributions.csv, luckey_contributions.csv
source("R/02_fec_tables.R")         # -> ../output/pac-tables.html
```

## Method notes / caveats
- Contributions = transaction types **24K/24Z**, memo entries (`MEMO_CD = X`)
  excluded, positive amounts only. Refunds are **not** netted, so Lockheed /
  Boeing totals run ~2–3% above OpenSecrets' published summaries — cite
  OpenSecrets for those headline totals. Anduril / Palantir figures match FEC
  exactly.
- Percentages (party, incumbency) are **dollar-weighted**.
