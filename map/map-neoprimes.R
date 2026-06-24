# Joshua Alley
# Map of neo-prime facilities 

# load packages
library(tidyverse)
library(sf)
library(maps)
library(tidygeocoder)
library(ggrepel)
library(patchwork)

# assumes working directory = this script's folder (pilots/neo-primes-map/)
facil_raw <- read_delim(
  "neo-primes-facilities.csv",
  delim = "|", na = "unknown", trim_ws = TRUE, show_col_types = FALSE
)

# 'function' is a reserved word in R -> rename to 'func'; add helper flags
facil <- facil_raw |>
  rename(func = `function`) |>
  mutate(
    layer       = factor(case_when(
                     layer == "talent-default" ~ "Legacy",
                     layer == "scale-up" ~ "Scale"),
                     levels = c("Legacy", "Scale")
                     ),
    # SpaceX = dual-use, shown as context, not in final maps
    dual_use    = firm == "SpaceX",          
    is_office   = func == "office",          # software/non-production sites
    operational = status == "operational",
    subsidy_yes = subsidy_flag == "yes"
  )

# --- geocode (cached, city-centroid) ----------------------------------------
# National map -> city centroids are plenty. Geocodes once and caches to disk;
# delete geocode-cache.csv to refresh. First run needs internet (OSM/Nominatim).
geo_cache <- "geocode-cache.csv"

geo_input <- facil |>
  filter(country == "USA", !is.na(city)) |>            # drop intl + ungeocodable Port Alpha
  mutate(city_clean = str_remove(city, "\\s*\\(.*\\)"),# "Los Angeles (Playa Vista)" -> "Los Angeles"
         query = paste(city_clean, state, "USA", sep = ", "))

if (file.exists(geo_cache)) {
  geo <- read_csv(geo_cache, show_col_types = FALSE)
} else {
  geo <- geo_input |>
    distinct(query) |>
    geocode(address = query, method = "osm", lat = lat, long = long)
  write_csv(geo, geo_cache)
}


facil_geo <- geo_input |> left_join(geo, by = "query")
missed <- filter(facil_geo, is.na(lat) | is.na(long))
if (nrow(missed) > 0)
  message("Ungeocoded (patch geocode-cache.csv by hand): ",
          paste(unique(missed$query), collapse = " | "))
facil_geo <- filter(facil_geo, !is.na(lat), !is.na(long))

# --- to sf, Albers equal-area CONUS (EPSG:5070) -----------------------------
pts <- st_as_sf(facil_geo, coords = c("long", "lat"), crs = 4326) |>
  st_transform(5070) |>
  arrange(layer)                              # talent-default first so scale-up draws on top

states <- maps::map("state", plot = FALSE, fill = TRUE) |>
  st_as_sf() |>
  st_transform(5070)

# subsets
pts_def <- filter(pts, !dual_use)             # defense-tech firms (the signal)
pts_spx <- filter(pts,  dual_use)             # SpaceX (neutral context)
pts_sub <- filter(pts_def, subsidy_yes)       # subsidy ring, defense-tech only

# label only the rhetorically loaded scale-up / subsidy plants
label_ids <- c(2, 39, 46, 54, 56, 72)         # Arsenal-1, Franklin, Cherokee, Ranger, Youngstown, Regent
pts_lab   <- filter(pts, id %in% label_ids)


# --- shared palette / theme / pieces ----------------------------------------
pal_layer <- c("Legacy" = "black", "Scale" = "#D55E00")

theme_map <- theme_void(base_size = 12) +
  theme(legend.position  = "bottom",
        plot.title       = element_text(face = "bold", size = 14),
        plot.subtitle    = element_text(color = "grey30"),
        plot.caption     = element_text(color = "grey45", hjust = 0, size = 8),
        strip.text       = element_text(face = "bold"))

base_layer <- list(
  geom_sf(data = states, fill = "grey", color = "white", linewidth = 0.3),
  coord_sf(crs = 5070, datum = NA)
)

cap <- paste0(
  nrow(pts_def), " facilities. ",
  "Rings mark state/federal siting subsidy."
)

# === VARIANT A — single-frame foreground/background hierarchy ================
# includes SpaceX as grey diamonds
pA <- ggplot() +
  base_layer +
  geom_sf(data = pts_spx, shape = 23, fill = "grey75", color = "grey45",
          size = 2.2, alpha = 0.8) +
  geom_sf(data = pts_def, aes(color = layer, size = layer), alpha = 0.85) +
  geom_sf(data = pts_sub, shape = 21, fill = NA, color = "black",
          size = 5, stroke = 1.1) +
  geom_text_repel(data = pts_lab, aes(label = facility_name, geometry = geometry),
                  stat = "sf_coordinates", size = 3, min.segment.length = 0,
                  box.padding = 0.6, seed = 1) +
  scale_color_manual(values = pal_layer, name = NULL) +
  scale_size_manual(values = c("Legacy" = 1.9, "Scale" = 3.3),
                    guide = "none") +
  labs(title = "New Defense Plants Follow State ",
       subtitle = "Neo-prime facilities: talent-default footprint vs. scale-up capacity",
       caption = cap) +
  theme_map
pA

# === VARIANT B — small multiples =====================

# this is the reported figure
pB <- ggplot() +
  geom_sf(data = states, fill = "grey", color = "white", linewidth = 0.3) +
  geom_sf(data = pts_def, aes(color = layer), size = 2.4, alpha = 0.85) +
  geom_sf(data = pts_sub, shape = 21, fill = NA, color = "black",
          size = 4.5, stroke = 1) +
  scale_color_manual(values = pal_layer, guide = "none") +
  coord_sf(crs = 5070, datum = NA) +
  facet_wrap(~layer, ncol = 2) +
  labs(title = "Legacy Facilities and Scale-Up Production",
       subtitle = "New Defense Contractors") +
  theme_map
pB
ggsave("map-scaleup.png", height = 4, width = 6)

# === VARIANT C — production geography only (drop software offices) ==========
# filter out HQ/office/software so the map is plants,
# test, and launch only.
pts_prod <- pts_def |> 
             filter(!is_office, func != "HQ") |>
            filter(dual_use != TRUE)
pC <- ggplot() +
  base_layer +
  facet_wrap(~ layer) +
  geom_sf(data = pts_prod, aes(color = layer, size = layer), alpha = 0.85) +
  geom_sf(data = filter(pts_prod, subsidy_yes), shape = 21, fill = NA,
          color = "black", size = 5, stroke = 1.1) +
  scale_color_manual(values = pal_layer, name = NULL) +
  scale_size_manual(values = c("Legacy" = 1.9, "Scale" = 3.3),
                    guide = "none") +
  labs(title = "Production / test / launch sites only (offices and HQs dropped)",
       caption = cap) +
  theme_map
pC


####### VARIANT D: facet by firm ############
pD <- ggplot() +
  facet_wrap(~ firm) +
  base_layer +
  geom_sf(data = pts_prod, aes(color = layer, size = layer), alpha = 0.85) +
  geom_sf(data = filter(pts_prod, subsidy_yes), shape = 21, fill = NA,
          color = "black", size = 5, stroke = 1.1) +
  scale_color_manual(values = pal_layer, name = NULL) +
  scale_size_manual(values = c("Legacy" = 1.9, "Scale" = 3.3),
                    guide = "none") +
  labs(title = "Where the plants actually are",
       subtitle = "Production / test / launch sites only (offices and HQs dropped)",
       caption = cap) +
  theme_map
pD
