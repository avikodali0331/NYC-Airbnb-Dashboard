suppressPackageStartupMessages({
  library(tidyverse)
  library(lubridate)
  library(shiny)
  library(shinyWidgets)
  library(bslib)
  library(bsicons)
  library(scales)
  library(leaflet)
  library(sf)
  library(DT)
  library(broom)        
})

snapshot <- "2025-11-01"
snapshot_date <- ymd(snapshot)
app_seed <- 597

listings_full <- readRDS("data/listings_full.rds")
amenities_list <- readRDS("data/amenities_list.rds")
neighborhoods <- readRDS("data/neighborhoods.rds")

summary_stats <- list(
  n_listings = nrow(listings_full),
  n_distinct_hosts = n_distinct(listings_full$host_id),
  n_reviews_total = sum(listings_full$n_reviews, na.rm = TRUE),
  snapshot_date = snapshot_date
)

explore_vars <- list(
  "Price (nightly)" = list(col = "price_numeric", type = "numeric"),
  "log(Price)" = list(col = "log_price", type = "numeric"),
  "Accommodates" = list(col = "accommodates", type = "numeric"),
  "Bedrooms" = list(col = "bedrooms", type = "numeric"),
  "Bathrooms" = list(col = "num_bathrooms", type = "numeric"),
  "Minimum nights" = list(col = "minimum_nights", type = "numeric"),
  "Number of reviews" = list(col = "number_of_reviews", type = "numeric"),
  "Review score (overall)" = list(col = "review_scores_rating", type = "numeric"),
  "Review score (cleanliness)" = list(col = "review_scores_cleanliness", type = "numeric"),
  "Reviews per month" = list(col = "reviews_per_month", type = "numeric"),
  "Host listings count" = list(col = "calculated_host_listings_count", type = "numeric"),
  "Years since first review" = list(col = "years_since_first_review", type = "numeric"),
  "Borough" = list(col = "borough", type = "categorical"),
  "Room type" = list(col = "room_type", type = "categorical"),
  "License status" = list(col = "license_status", type = "categorical"),
  "Compliance category" = list(col = "compliance_status", type = "categorical"),
  "Superhost" = list(col = "host_is_superhost", type = "categorical")
)

model_predictors <- list(
  "Room type" = "room_type",
  "Accommodates" = "accommodates",
  "Bedrooms" = "bedrooms",
  "Bathrooms" = "num_bathrooms",
  "Borough" = "borough",
  "Number of amenities" = "amenity_count",
  "Review score (overall)" = "review_scores_rating",
  "Host listings count" = "calculated_host_listings_count",
  "Minimum nights" = "minimum_nights",
  "Superhost" = "host_is_superhost",
  "Years since first review" = "years_since_first_review"
)

boroughs       <- levels(listings_full$borough)
room_types     <- levels(listings_full$room_type)
neighbourhoods <- sort(unique(as.character(listings_full$neighbourhood_cleansed)))

neighborhood_by_borough <- listings_full %>%
  distinct(borough, neighbourhood_cleansed) %>%
  arrange(borough, neighbourhood_cleansed) %>%
  with(split(as.character(neighbourhood_cleansed), borough))

price_range_default <- listings_full$price_numeric %>%
  quantile(c(0.01, 0.99), na.rm = TRUE) %>%
  unname() %>%
  round()

QUESTIONS <- list(
  Q1 = "Where is the money? Price and revenue across boroughs and neighbourhoods.",
  Q2 = "What drives the price of a listing? Listing attributes vs. location.",
  Q3 = "Hobbyists vs. commercial operators. How concentrated is the market?",
  Q4 = "Reputation and reviews. Do scores predict price and longevity?",
  Q5 = "The regulatory frontier. Local Law 18 and the minimum-nights distribution."
)

pal_categorical <- c("#0072B2", "#E69F00", "#009E73", "#CC79A7",
                     "#56B4E9", "#D55E00", "#F0E442", "#999999")

pal_sequential <- "YlOrRd"

borough_colors <- setNames(pal_categorical[seq_along(boroughs)], boroughs)

theme_app <- theme_minimal(base_size = 12) +
  theme(
    plot.title       = element_text(face = "bold", size = 14),
    plot.subtitle    = element_text(color = "grey40"),
    panel.grid.minor = element_blank(),
    legend.position  = "bottom",
    strip.text       = element_text(face = "bold")
  )

app_theme <- bs_theme(
  version    = 5,
  bootswatch = "flatly",
  primary    = "#0072B2",
  base_font  = font_google("Inter")
)

fmt_dollar <- scales::label_dollar(accuracy = 1)
fmt_pct    <- scales::label_percent(accuracy = 0.1)
fmt_int    <- scales::label_comma(accuracy = 1)

for (f in list.files("R", pattern = "\\.R$", full.names = TRUE)) source(f)
