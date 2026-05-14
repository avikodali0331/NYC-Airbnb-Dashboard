Required packages (for R version 4.3 or later):

- shiny

- bslib

- bsicons

- tidyverse

- scales

- leaflet

- sf

- DT

- broom

- jsonlite

- shinyWidgets

- htmltools

You can download the raw data from Inside Airbnb. Specifically, look for the NYC archived data for data with prices, with this snapshot being from November 1, 2025. You could also run the data_prep.R file itself to download this data. Otherwise, if downloading from the website, you need:

- listings.csv.gz

- reviews.csv.gz

- calendar.csv.gz

- neighbourhoods.geojson

After downloading, put this data in the data/raw folder.

To run the app, just run the command shiny::runApp("app.R") in the project's root directory (where the app.R file is).
