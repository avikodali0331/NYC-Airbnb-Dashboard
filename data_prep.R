library(tidyverse)
library(lubridate)
library(jsonlite)
library(sf)

base_url <- "http://data.insideairbnb.com/united-states/ny/new-york-city/2025-11-01/data/"

if (!dir.exists("data/raw")) dir.create("data/raw", recursive = TRUE)
if (!dir.exists("data")) dir.create("data")

download_if_needed <- function(filename) {
  dest_path <- file.path("data/raw", filename)
  if (!file.exists(dest_path)) {
    download.file(paste0(base_url, filename), dest_path, mode = "wb")
  }
  return(dest_path)
}

listings_dl <- download_if_needed("listings.csv.gz")
reviews_dl<- download_if_needed("reviews.csv.gz")
calendar_dl <- download_if_needed("calendar.csv.gz")
if (!file.exists("data/raw/neighbourhoods.geojson")) {
  download.file("http://data.insideairbnb.com/united-states/ny/new-york-city/2025-11-01/visualisations/neighbourhoods.geojson", 
                "data/raw/neighbourhoods.geojson", mode = "wb")
  }

listings_raw <- read_csv(listings_dl)
reviews_raw <- read_csv(reviews_dl)
calendar_raw <- read_csv(calendar_dl)
neighborhoods_raw <- st_read("data/raw/neighbourhoods.geojson", quiet = TRUE) %>% st_make_valid()

listings <- listings_raw %>% 
  mutate(
    price_numeric = parse_number(price),
    log_price = log(price_numeric),
    host_response_rate_numeric = parse_number(host_response_rate) / 100,
    host_acceptance_rate_numeric = parse_number(host_acceptance_rate) / 100,
    num_bathrooms = case_when(
      !is.na(bathrooms) ~ bathrooms,
      str_detect(bathrooms_text, "[Hh]alf") ~ 0.5,
      TRUE ~ as.numeric(str_extract(bathrooms_text, "^[0-9.]+"))
    ),
    shared_bathroom = str_detect(coalesce(bathrooms_text, ""), "shared"),
    host_since = ymd(host_since),
    first_review = ymd(first_review),
    last_review = ymd(last_review),
    years_since_first_review = as.numeric(difftime(ymd("2025-11-01"), first_review, units = "days")) / 365,
    license_status = case_when(
      is.na(license) ~ "Unlicensed",
      str_detect(license, "[Ee]xempt") ~ "Exempt",
      str_detect(license, "^OSE-STRREG") ~ "Registered",
      TRUE ~ "Other"
    ) %>% factor(levels = c("Registered", "Exempt", "Unlicensed", "Other")),
    compliance_status = case_when(
      minimum_nights >= 30 ~ "Compliant",
      room_type == "Entire home/apt" & minimum_nights < 30 ~ "Likely non-compliant",
      TRUE ~ "Ambiguous"
    ),
    room_type = factor(room_type),
    borough = factor(neighbourhood_group_cleansed),
  ) %>% 
  mutate(has_price = !is.na(price_numeric) & price_numeric > 0)

amenities_list <- listings %>% 
  select(id, amenities) %>% 
  mutate(amenity_list = map(amenities, ~ {
    as.character(tryCatch(fromJSON(.x), error = function(e) character(0)))
  })) %>%
  select(id, amenity_list) %>%
  unnest(amenity_list) %>%
  rename(amenity = amenity_list) %>%
  mutate(amenity = str_trim(amenity))  %>% 
  rename(listing_id = id)

amenities_count <- amenities_list %>% 
  group_by(listing_id) %>% 
  summarise(amenity_count = n())

listings_full <- listings %>% 
  left_join(amenities_count, by = c("id" = "listing_id")) %>% 
  mutate(amenity_count = replace_na(amenity_count, 0L))

host_listing_counts <- listings_full %>%
  count(host_id, name = "host_n_listings")

listings_full <- listings_full %>%
  group_by(host_id) %>%
  mutate(host_n_listings = n()) %>%
  ungroup() %>%
  mutate(host_type = factor(
    case_when(
      host_n_listings == 1 ~ "Single-listing host",
      host_n_listings <= 4 ~ "Small operator (2-4)",
      TRUE                 ~ "Commercial (5+)"
    ),
    levels = c("Single-listing host", "Small operator (2-4)", "Commercial (5+)")
  ))

reviews <- reviews_raw %>% 
  group_by(listing_id) %>%
  summarise(
    n_reviews = n(),
    first_obs_review = min(date),
    last_obs_review = max(date),
    .groups = "drop"
  )

calendar <- calendar_raw %>%
  mutate(
    available = available == TRUE,
    date = ymd(date),
    in_30 = date <= ymd("2025-11-01") + 30,
    in_60 = date <= ymd("2025-11-01") + 60,
    in_90 = date <= ymd("2025-11-01") + 90
  ) %>%
  group_by(listing_id) %>%
  summarize(
    cal_days_available_30 = sum(available & in_30, na.rm = TRUE),
    cal_days_available_60 = sum(available & in_60, na.rm = TRUE),
    cal_days_available_90 = sum(available & in_90, na.rm = TRUE),
    cal_days_available_365 = sum(available, na.rm = TRUE),
    cal_pct_available_365 = mean(available, na.rm = TRUE),
    cal_min_nights_min = min(minimum_nights, na.rm = TRUE),
    cal_min_nights_max = max(minimum_nights,na.rm = TRUE),
    cal_min_nights_varies = n_distinct(minimum_nights) > 1,
    .groups = "drop"
  )

neighborhood_stats <- listings %>%
  filter(has_price) %>%
  group_by(neighbourhood = neighbourhood_cleansed,
           neighbourhood_group = neighbourhood_group_cleansed) %>%
  summarise(
    n_listings_priced = n(),
    median_price = median(price_numeric, na.rm = TRUE),
    median_price_entire = median(price_numeric[room_type == "Entire home/apt"], na.rm = TRUE),
    share_entire = mean(room_type == "Entire home/apt"),
    median_review = median(review_scores_rating, na.rm = TRUE),
    .groups = "drop"
  )

neighborhood_density <- listings %>% 
  group_by(neighbourhood = neighbourhood_cleansed) %>% 
  summarise(n_listings_all = n())

neighborhoods <- neighborhoods_raw %>%
  left_join(neighborhood_stats, by = c("neighbourhood", "neighbourhood_group")) %>%
  left_join(neighborhood_density, by = "neighbourhood") %>% 
  mutate(
    n_listings_priced = replace_na(n_listings_priced, 0L),
    n_listings_all = replace_na(n_listings_all, 0L)
  )

listings_full <- listings_full %>%
  left_join(reviews, by = c("id" = "listing_id")) %>%
  left_join(calendar, by = c("id" = "listing_id")) %>%
  rename(listing_id = id) %>%
  mutate(is_active = has_price & availability_365 > 0 & number_of_reviews_ltm > 0)

saveRDS(listings_full, "data/listings_full.rds")
saveRDS(amenities_list, "data/amenities_list.rds")
saveRDS(neighborhoods, "data/neighborhoods.rds")