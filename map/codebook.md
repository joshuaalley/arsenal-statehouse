# Neo-Primes Facility Map — Dataset Codebook

**Built:** 2026-06-12 | **File:** `neo-primes-facilities.csv` | **Rows:** 75 facilities | **Firms:** 20 | **Delimiter:** pipe (`|`)

Built for a mappable inventory of post-2015 venture-backed US defense-tech firms ("neo-primes"). Deliberately broad across firms and across each firm's footprint so the map is NOT over-indexed on Anduril's flagship Arsenal-1 (which is 1 row of 75, and 1 of 14 Anduril rows). Source: five parallel agent sweeps, fragments in `fragments/`.

## How to load in R

Pipe-delimited because addresses and subsidy notes contain commas:

```r
library(readr); library(dplyr); library(tidygeocoder)

d <- read_delim("neo-primes-facilities.csv", delim = "|",
                trim_ws = TRUE, na = "unknown")

# Geocode. Street where present, else city+state; non-US handled by country.
d <- d |>
  mutate(geo_query = ifelse(!is.na(street_address),
                            paste(street_address, city, state, country, sep = ", "),
                            paste(city, state, country, sep = ", "))) |>
  geocode(address = geo_query, method = "osm", lat = lat, long = long)
```

`na = "unknown"` turns every literal "unknown" into `NA` on load — so missing employment/sqft/year/address read as `NA`, not strings. Note that flips `subsidy_flag` "unknown"→NA too, leaving "yes"/"no"; if you want to keep "unknown" as a level there, drop the global `na` and convert per-column.

## Schema

| column | type | values / notes |
|---|---|---|
| id | int | 1–75, stable key |
| firm | chr | 20 firms, normalized casing (e.g. "Anduril", "Palantir") |
| facility_name | chr | site label |
| function | chr | HQ / R&D / manufacturing / test / launch / office / mixed |
| layer | chr | **talent-default** / **scale-up** / unclear — the analytic flag (see below) |
| street_address | chr | street where sourceable, else "unknown" (geocode at city level) |
| city | chr | city or county; a few are metro labels e.g. "Boardman Township (Youngstown)" |
| state | chr | US state/DC; uniformly "unknown" for all non-US rows (use country + city) |
| country | chr | USA / Australia / UAE / Ukraine / United Kingdom |
| status | chr | operational / under-construction / announced / closed / unknown |
| year | int | operational year if known, else announced/groundbreak year; notes say which |
| employment | int | headcount; many are **projections** — see notes per row |
| sqft | int | facility size; some are post-expansion targets — see notes |
| subsidy_flag | chr | yes / no / unknown (state/local/federal incentive tied to the siting) |
| subsidy_detail | chr | amount + source + year where flag=yes |
| source_url | chr | one source per row |
| confidence | chr | A = company/SEC/state-award/gov · B = trade/metro press · C = aggregator/wiki/inference |
| notes | chr | context; flags projections, double-counts, scoping |

## The analytic flag: `layer`

Directly operationalizes the comparison between legacy and scale-up:

- **legacy (52 rows):** HQ / R&D / office, or sites in established defense-tech/aerospace metros (greater LA, Bay Area, San Diego, Denver/Colorado Springs, DC-NoVA, Dallas-Austin, Seattle) not recruited by a subsidy package. Politically inert for the siting argument.
- **scale-up (23 rows):** purpose-built/greenfield manufacturing or test-at-scale, especially subsidy-linked. The politically interesting layer — where the statehouse-deal story lives.

`layer` is an agent judgment call; `function` + `subsidy_flag` are the raw inputs, so you can re-derive your own coding in R if you disagree with any call.

## Coverage

**Firms (20):** Anduril (14), SpaceX (9), Shield AI (7), Palantir (6), Saronic (6), Hadrian (5), Castelion (4), Epirus (3), + emerging tier (21 across Ursa Major, Apex, Skydio, Mach Industries, True Anomaly, Firestorm Labs, Vatn Systems, Divergent Technologies, Scale AI, Regent, CHAOS Industries, Senra Systems).

**Geography:** 20 US states/DC + 4 countries. **California dominates** (~30 rows) — itself the headline evidence for the talent-default layer. Scale-up sites are dispersed: OH, MS, RI, AL, LA, AZ, NM, TX.

**Confidence:** A = 31 · B = 31 · C = 13. (~41% primary-sourced; the C rows are flagged below.)

**Layer:** legacy = 52 · scale-up = 23.

**Confirmed subsidy (flag=yes, 8):** Arsenal-1 OH (Anduril), Bastrop TX (SpaceX), Franklin LA (Saronic), Cherokee AL (Hadrian F4, federal Navy $), Midland TX + Project Ranger NM (Castelion), Youngstown OH (Ursa Major), North Kingstown RI (Regent). One more carries a subsidy hint with flag=unknown (Hadrian F3 Mesa AZ — AZ Commerce page 403'd in-sweep).

## Adequacy assessment

**Known limits — design around these:**
1. **Street addresses sparse (~25 of 75).** Geocode most rows at city centroid, not rooftop. Fine for a national map; not for intra-metro precision.
2. **Port Alpha (id 42) is ungeocodable** — site not yet selected. Drop it or plot as a "TBD" annotation. Do NOT geocode it to Brownsville (that's an unconfirmed candidate).
3. **SpaceX scoping (ids 15–23).** SpaceX is mostly not defense and its big sites can visually dominate. Every SpaceX row's `notes` carries a defense-relevance tag (Starshield / NSSL / dual-use). Decide: include all, symbolize separately, restrict to defense subset (Vandenberg, Cape, KSC, Redmond, Bastrop), or exclude. The flag lets you do any of these.
4. **Software offices.** Palantir (all 6) and Scale AI (3) are offices, not factories — `function = office`, no manufacturing. Filter on `function` if the map is about production geography.
5. **Employment/sqft are often projections** (full-build-out promises, not current). Don't size markers by these without reading `notes`. Many are also `NA`.
6. **Possible double-count:** SpaceX Starbase (16) and the adjacent Brownsville office (17) — merge if you don't want two markers on one complex.
7. **Non-US rows (5):** Anduril Ghost Shark (Sydney AU), Shield AI Abu Dhabi/Kyiv/Melbourne, Palantir London. All carry `state = unknown` by convention (city + country geocode them); filter on `country == "USA"` for a US-only map.

**C-confidence rows to treat as provisional (13):** Anduril Huntsville/Seattle/DC/Numerica-Broomfield/Camp Pendleton; Saronic Austin-Production/Galveston/San Diego; Hadrian First-R&D-Hawthorne; True Anomaly Long Beach; Scale St. Louis. Map them, but consider a confidence aesthetic (alpha/shape) so provisional sites read as such.


## Provenance

Five parallel `general-purpose` AI agent sweeps (Claude Opus 4.8), 2026-06-12, ~73 combined searches, quote-or-skip discipline, no invented coordinates (PI geocodes from addresses in R). Per-sweep findings, source reasoning, and excluded-firm notes are in `fragments/*.md`. One structural fix on consolidation: the Port Alpha row was missing its `subsidy_detail` field in the source fragment (16 cols); corrected to 17 here.
