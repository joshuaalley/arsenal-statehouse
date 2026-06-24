# Replication materials for "The Arsenal and the Statehouse."

1. **`map/`** — a national map of new-defense-firm facilities, coded by
   *layer* (legacy footprint vs. scale-up capacity).
2. **`fec/`** — the campaign-finance table from FEC data

All code in R. Small derived datasets are committed so the analysis runs out
of the box; other scripts can pull that data again from public sources (FEC bulk data, OpenFEC
API, OpenStreetMap geocoding).

## Quick start

```r
install.packages(c("tidyverse","sf","maps","tidygeocoder","ggrepel",
                   "patchwork","gt","jsonlite"))

# Tables (runs off committed extracts; no download needed)
setwd("fec");  source("R/02_fec_tables.R")   # -> fec/output/pac-tables.html

# Map (first run geocodes via OSM, then caches)
setwd("../map"); source("map-neoprimes.R")
```

## Layout
```
replication/
  fec/
    R/00_fec_functions.R     FEC bulk-file readers + coding helpers
    R/01_fec_build.R         raw FEC -> data/*.csv  (small, committed)
    R/02_fec_tables.R        data/*.csv -> output/pac-tables.html  (gt)
    data/                    committed tidy extracts (pac_contributions, luckey)
    data-raw/                download-fec.R + provenance README (raw files git-ignored)
    output/                  rendered HTML tables
  map/
    map-neoprimes.R          the facility map (variants A–E + SoCal inset)
    neo-primes-facilities.csv  75 facilities, 20 firms (pipe-delimited; see codebook)
    codebook.md              schema, coding rules, adequacy notes
```

## Important notes
- **FEC**: Anduril / Palantir PAC figures are exact recomputations from FEC bulk
  data. Lockheed / Boeing totals are ~2–3% above OpenSecrets (refunds not
  netted). Full notes in `fec/data-raw/README.md`.
- **Map**: city-centroid geocoding for the national map; `layer`, `subsidy_flag`, and `confidence` are coded judgments —
- See `fec/data-raw/README.md` and `map/codebook.md` for per-source
provenance.
