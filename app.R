source("global.R")

ui <- page_navbar(
  title = "NYC Airbnb Explorer",
  theme = app_theme,
  fillable = TRUE,
  
  sidebar = sidebar(
    width = 300, open = TRUE,
    
    h5("Filters"),
    
    selectizeInput(
      "boroughs", "Borough",
      choices = boroughs,
      selected = NULL,
      multiple = TRUE,
      options = list(placeholder = "All boroughs")
    ),
    
    selectizeInput(
      "neighborhoods", "Neighborhood",
      choices = neighborhoods,
      selected = NULL,
      multiple = TRUE,
      options = list(placeholder = "All neighborhoods")
    ),
    
    selectizeInput(
      "room_types", "Room type",
      choices = room_types,
      selected = NULL,
      multiple = TRUE,
      options = list(placeholder = "All room types")
    ),
    
    sliderInput(
      "price_range", "Price ($/night)",
      min = price_range_default[1],
      max = price_range_default[2],
      value = price_range_default,
      step = 5,
      pre = "$"
    ),
    
    sliderInput(
      "min_nights", "Minimum nights",
      min = 1,
      max = 365,
      value = c(1, 365),
      step = 1
    ),
    
    numericRangeInput(
      inputId = "number_of_reviews",
      label = "Number of reviews:",
      value = c(0, 3817)
    ),
    
    hr(),
    
    textOutput("filter_summary"),
    
    actionButton("reset_filters", "Reset filters",
                 width = "100%", class = "btn-sm")
  ),
  
  nav_panel(
    "Overview",
    layout_columns(
      col_widths = c(3, 3, 3, 3),
      value_box(
        title = "Listings",
        value = fmt_int(summary_stats$n_listings),
        showcase = bs_icon("house-fill"),
        theme = "primary"
      ),
      value_box(
        title = "Hosts",
        value = fmt_int(summary_stats$n_distinct_hosts),
        showcase = bs_icon("people-fill"),
        theme = "secondary"
      ),
      value_box(
        title = "Reviews",
        value = fmt_int(summary_stats$n_reviews_total),
        showcase = bs_icon("star-fill"),
        theme = "warning"
      ),
      value_box(
        title = "Snapshot date",
        value = format(summary_stats$snapshot_date, "%b %d, %Y"),
        showcase = bs_icon("calendar-event"),
        theme = "info"
      )
    ),
    
    card(
      card_header("About this dataset"),
      card_body(
        p(
          "This app explores the ",
          a("Inside Airbnb", href = "http://insideairbnb.com", target = "_blank"), " snapshot of New York City short-term rental listings. The snapshot was scraped on ",
          strong(format(snapshot_date, "%B %d, %Y")), 
          " and contains ", strong(fmt_int(summary_stats$n_listings)),
          " listings from ", strong(fmt_int(summary_stats$n_distinct_hosts)),
          " distinct hosts across all five NYC boroughs."
        ),
        p(
          "Use the filters in the sidebar to subset the data, then explore the tabs above to investigate the questions below. The ",
          em("Map"), " tab shows where listings are concentrated, the ",
          em("Modeling"), " tab fits regressions for nightly price, the ",
          em("Hosts"), " tab examines market concentration, and the", 
          em("Amenities"), " tab shows each amenity for each Airbnb listing"
        )
      )
    ),
    
    card(
      card_header("Questions this app is designed to answer"),
      card_body(
        tags$ol(
          tags$li(strong("Q1: "), QUESTIONS$Q1),
          tags$li(strong("Q2: "), QUESTIONS$Q2),
          tags$li(strong("Q3: "), QUESTIONS$Q3),
          tags$li(strong("Q4: "), QUESTIONS$Q4),
          tags$li(strong("Q5: "), QUESTIONS$Q5)
        )
      )
    )
  ),
  nav_panel(
    "Map",
    
    layout_sidebar(
      sidebar = sidebar(
        width = 280, position = "right",
        h6("Map controls"),
        selectInput(
          "map_metric", "Color polygons by:",
          choices = c(
            "Median nightly price" = "median_price",
            "Median nightly price (entire home/apt)" = "median_price_entire",
            "Median annual revenue" = "median_revenue",
            "Listing density (count)" = "n_listings",
            "Share entire home/apt" = "share_entire",
            "Median review score" = "median_review"
          ),
          selected = "median_price"
        ),
        hr(),
        checkboxInput("show_points", "Show individual listings", value = FALSE),
        hr(),
        p(
          class = "small text-muted",
          "Click a neighborhood to add it to the filter. ",
          "Hover to see its stats. Empty polygons (grey) have no listings in the current filter."
        )
      ),
      
      card(
        full_screen = TRUE,
        card_header(textOutput("map_title", inline = TRUE)),
        card_body(
          padding = 0,
          leafletOutput("map", height = "70vh")
        )
      )
    )
  ),
  nav_panel(
    "Explore",
    
    layout_sidebar(
      sidebar = sidebar(
        width = 280, position = "right",
        h6("Variables"),
        
        selectInput(
          "explore_x", "X variable",
          choices = setNames(names(explore_vars), names(explore_vars)),
          selected = "Price (nightly)"
        ),
        
        selectInput(
          "explore_y", "Y variable (optional)",
          choices = c("(none)" = "", setNames(names(explore_vars), names(explore_vars))),
          selected = ""
        ),
        
        hr(),
        
        checkboxInput("explore_log_x", "Log scale on X", value = FALSE),
        checkboxInput("explore_log_y", "Log scale on Y", value = FALSE),
        
        hr(),
        p(class = "small text-muted",
          "Plot type is chosen automatically based on the variable types. ",
          "Numeric x numeric -> scatter with smoother. ",
          "Numeric x categorical -> boxplot. ",
          "Categorical x categorical -> stacked bar."
        )
      ),
      
      card(
        full_screen = TRUE,
        card_header(textOutput("explore_title", inline = TRUE)),
        card_body(plotOutput("explore_plot", height = "70vh"))
      )
    )
  ),
  nav_panel(
    "Modeling",
    
    layout_sidebar(
      sidebar = sidebar(
        width = 320, position = "right",
        
        h6("Model specification"),
        
        radioButtons(
          "model_response", "Response variable",
          choices = c("Price" = "price_numeric",
                      "log(Price)" = "log_price"),
          selected = "log_price"
        ),
        
        checkboxGroupInput(
          "model_predictors", "Predictors",
          choices  = setNames(unname(unlist(model_predictors)),
                              names(model_predictors)),
          selected = c("room_type", "accommodates", "bedrooms",
                       "num_bathrooms", "review_scores_rating")
        ),
        
        hr(),
        
        h6("Cross-validation"),
        sliderInput("cv_folds", "Number of folds (k)",
                    min = 3, max = 20, value = 10, step = 1),
        actionButton("run_cv", "Estimate out-of-sample performance",
                     class = "btn-primary btn-sm", width = "100%"),
        
        hr(),
        
        h6("Bootstrap"),
        sliderInput("boot_reps", "Replications (B)",
                    min = 50, max = 1000, value = 200, step = 50),
        actionButton("run_boot", "Bootstrap coefficients",
                     class = "btn-primary btn-sm", width = "100%")
      ),
      
      navset_card_underline(
        nav_panel(
          "Model summary",
          layout_columns(
            col_widths = c(7, 5),
            card(
              card_header("Coefficient estimates"),
              card_body(DTOutput("model_coef_table"))
            ),
            card(
              card_header("Fit statistics"),
              card_body(uiOutput("model_fit_stats"))
            )
          )
        ),
        nav_panel(
          "Diagnostics",
          layout_columns(
            col_widths = c(6, 6),
            card(card_header("Residuals vs. fitted"),
                 card_body(plotOutput("model_resid_plot", height = "350px"))),
            card(card_header("QQ-plot of residuals"),
                 card_body(plotOutput("model_qq_plot", height = "350px")))
          )
        ),
        nav_panel(
          "Cross-validation",
          card(
            card_header("Out-of-sample performance"),
            card_body(uiOutput("cv_results"))
          )
        ),
        nav_panel(
          "Bootstrap",
          layout_columns(
            col_widths = c(7, 5),
            card(
              card_header("lm() vs. bootstrap standard errors"),
              card_body(DTOutput("boot_se_table"))
            ),
            card(
              card_header("Bootstrap distribution"),
              card_body(
                selectInput("boot_focus_coef", "Coefficient",
                            choices = NULL, width = "100%"),
                plotOutput("boot_hist", height = "300px")
              )
            )
          )
        )
      )
    )
  ),
  nav_panel(
    "Hosts",
    
    layout_sidebar(
      sidebar = sidebar(
        width = 280, position = "right",
        
        h6("Concentration metric"),
        
        radioButtons(
          "host_metric", NULL,
          choices = c(
            "Listings"= "listings",
            "Reviews (lifetime)" = "reviews",
            "Estimated revenue" = "revenue"
          ),
          selected = "listings"
        ),
        
        hr(),
        
        p(class = "small text-muted",
          "The Lorenz curve shows the cumulative share of the chosen metric controlled by the bottom X% of hosts. Perfect equality would be the diagonal line.",
          "The further the curve falls below the diagonal, the more concentrated the market.")
      ),
      
      navset_card_underline(
          nav_panel(
          "Concentration",
          
          layout_columns(
            col_widths = c(4, 4, 4),
            value_box(
              title = "Top 1% of hosts control",
              value = textOutput("host_top1"),
              showcase = bs_icon("trophy-fill"),
              theme = "primary"
            ),
            value_box(
              title = "Top 5% of hosts control",
              value = textOutput("host_top5"),
              showcase = bs_icon("award-fill"),
              theme = "secondary"
            ),
            value_box(
              title = "Top 10% of hosts control",
              value = textOutput("host_top10"),
              showcase = bs_icon("star-fill"),
              theme = "info"
            )
          ),
          
          layout_columns(
            col_widths = c(7, 5),
            card(
              full_screen = TRUE,
              card_header(textOutput("host_lorenz_title", inline = TRUE)),
              card_body(plotOutput("host_lorenz_plot", height = "450px"))
            ),
            card(
              full_screen = TRUE,
              card_header("Largest host portfolios"),
              card_body(DTOutput("host_top_table"))
            )
          )
        ),
        nav_panel(
          "Hobbyist vs. commercial",
          
          p(class = "text-muted",
            "Listings grouped by host portfolio size: single-listing hosts (1 listing), small operators (2-4), and commercial operators (5+). ",
            "Comparisons respect the sidebar filters."),
          
          layout_columns(
            col_widths = c(6, 6),
            card(
              card_header("Price by host type"),
              card_body(plotOutput("host_type_price", height = "320px"))
            ),
            card(
              card_header("Room-type mix"),
              card_body(plotOutput("host_type_room", height = "320px"))
            )
          ),
          
          layout_columns(
            col_widths = c(6, 6),
            card(
              card_header("Borough mix"),
              card_body(plotOutput("host_type_borough", height = "320px"))
            ),
            card(
              card_header("Review score"),
              card_body(plotOutput("host_type_review", height = "320px"))
            )
          )
        )
        
      )
    )
  ),
  nav_panel(
    "Amenities",
    
    navset_card_underline(
      nav_panel(
        "Top amenities",
        card_body(
          p(class = "text-muted",
            "The 25 most-listed amenities across the current filter. ",
            "Sorted by frequency."),
          plotOutput("amenity_top_plot", height = "600px")
        )
      ),
      nav_panel(
        "Price comparison",
        card_body(
          layout_columns(
            col_widths = c(4, 8),
            div(
              selectInput("amenity_pick", "Amenity",
                          choices = NULL, selected = "Pool"),
              uiOutput("amenity_compare_stats")
            ),
            card(
              card_header(textOutput("amenity_compare_title", inline = TRUE)),
              card_body(plotOutput("amenity_compare_plot", height = "400px"))
            )
          ),
          p(class = "small text-muted",
            "Median nightly price for listings advertising the chosen amenity vs. those that don't, within the current sidebar filter.")
        )
      )
    )
  )
)

server <- function(input, output, session) {
  
  filtered_listings <- reactive({
    apply_filters(
      listings_full,
      boroughs = input$boroughs,
      neighborhoods = input$neighborhoods,
      room_types = input$room_types,
      price_range = input$price_range,
      min_nights_range = input$min_nights,
      n_reviews_range  = input$number_of_reviews
    )
  })
  
  observeEvent(input$boroughs, {
    new_choices <- if (length(input$boroughs) == 0)
      neighborhoods
    else
      sort(unlist(neighborhood_by_borough[input$boroughs], use.names = FALSE))
    
    keep <- intersect(input$neighborhoods, new_choices)
    
    updateSelectizeInput(session, "neighborhoods",
                         choices = new_choices, selected = keep)
  }, ignoreNULL = FALSE)
  
  observeEvent(input$reset_filters, {
    updateSelectizeInput(session, "boroughs", selected = character(0))
    updateSelectizeInput(session, "neighborhoods", selected = character(0))
    updateSelectizeInput(session, "room_types", selected = character(0))
    updateSliderInput(session, "price_range", value = price_range_default)
    updateSliderInput(session, "min_nights", value = c(1, 365))
    updateNumericRangeInput(session, "number_of_reviews", value = c(0, max(listings_full$number_of_reviews, na.rm = TRUE)))
  })
  
  output$filter_summary <- renderText({
    n <- nrow(filtered_listings())
    pct <- 100 * n / nrow(listings_full)
    sprintf("%s listings (%.1f%% of dataset)", fmt_int(n), pct)
  })
  
  neighborhood_metrics <- reactive({
    filtered_listings() %>%
      group_by(neighbourhood = neighbourhood_cleansed) %>%
      summarise(
        n_listings = n(),
        n_listings_priced = sum(has_price, na.rm = TRUE),
        median_price = median(price_numeric, na.rm = TRUE),
        median_price_entire = median(price_numeric[room_type == "Entire home/apt"], na.rm = TRUE),
        share_entire = mean(room_type == "Entire home/apt"),
        median_review = median(review_scores_rating, na.rm = TRUE),
        median_revenue = median(estimated_revenue_l365d[estimated_revenue_l365d > 0], na.rm = TRUE),
        .groups = "drop"
      )
  })
  
  map <- reactive({
    neighborhoods %>%
      select(neighbourhood, neighbourhood_group, geometry) %>%
      left_join(neighborhood_metrics(), by = "neighbourhood")
  })
  
  output$map_title <- renderText({
    metric_label <- switch(input$map_metric,
                           median_price = "Median nightly price",
                           median_price_entire = "Median nightly price (entire homes only)",
                           median_revenue = "Median annual revenue",
                           n_listings_priced = "Number of listings",
                           share_entire = "Share of listings that are entire homes",
                           median_review = "Median review score"
    )
    paste0(metric_label, " by neighborhood")
  })
  
  output$map <- renderLeaflet({
    leaflet(neighborhoods) %>%
      addProviderTiles("CartoDB.Positron") %>%
      setView(lng = -73.95, lat = 40.72, zoom = 11) %>%
      addPolygons(
        layerId = ~neighbourhood,
        fillColor = "#cccccc",
        fillOpacity = 0.7,
        color = "white",
        weight = 1,
        opacity = 1
      )
  })
  
  observe({
    m  <- map()
    values <- m[[input$map_metric]]
    
    if (all(is.na(values))) {
      showNotification(
        "No listings match the current filters. Loosen the filters to see the map.",
        type = "warning", duration = 4
      )
      leafletProxy("map", data = m) %>%
        clearShapes() %>%
        clearControls() %>%
        addPolygons(
          layerId = ~neighbourhood,
          fillColor = "#cccccc",
          fillOpacity = 0.5,
          color = "white",
          weight = 1,
          opacity = 1,
          label = ~paste0(neighbourhood, " (no listings in this filter)")
        )
      return()
    }
    
    fmt <- switch(input$map_metric,
                  median_price = label_dollar(accuracy = 1),
                  median_price_entire = label_dollar(accuracy = 1),
                  median_revenue = label_dollar(accuracy = 1),
                  n_listings = label_comma(accuracy = 1),
                  share_entire = label_percent(accuracy = 1),
                  median_review = label_number(accuracy = 0.1)
    )
    legend_title <- switch(input$map_metric,
                           median_price = "Median nightly price",
                           median_price_entire = "Median price (entire homes)",
                           median_revenue = "Median annual revenue",
                           n_listings = "Number of listings",
                           share_entire = "Share entire homes",
                           median_review = "Median review score"
    )
    
    pal <- colorQuantile(palette = pal_sequential, domain = values,
                         n = 9, na.color = "#cccccc")
    breaks <- quantile(values, probs = seq(0, 1, length.out = 10), na.rm = TRUE)
    labels <- sprintf("%s – %s", fmt(breaks[-length(breaks)]),
                      fmt(breaks[-1]))
    
    popups <- sprintf(
      "<strong>%s</strong> (%s)<br/>Listings: %s<br/>Median price: %s<br/>Median review: %s",
      m$neighbourhood,
      m$neighbourhood_group,
      fmt_int(replace_na(m$n_listings, 0)),
      ifelse(is.na(m$median_price), "—", fmt_dollar(m$median_price)),
      ifelse(is.na(m$median_review), "—", round(m$median_review, 2))
    )
    
    leafletProxy("map", data = m) %>%
      clearShapes() %>%
      clearControls() %>%
      addPolygons(
        layerId = ~neighbourhood,
        fillColor = ~pal(values),
        fillOpacity = 0.75,
        color = "white",
        weight = 1,
        opacity = 1,
        label = lapply(popups, htmltools::HTML),
        highlightOptions = highlightOptions(
          weight = 2,
          color = "#333333",
          fillOpacity = 0.85,
          bringToFront = TRUE
        )
      ) %>%
      addLegend(
        position = "bottomright",
        colors = unique(pal(sort(values))),
        labels = labels,
        title = legend_title,
        na.label = "No data",
        opacity = 0.85
      )
  })
  
  observeEvent(input$map_shape_click, {
    clicked <- input$map_shape_click$id
    if (is.null(clicked) || clicked == "") return()
    
    current <- input$neighbourhoods
    new_selection <- if (clicked %in% current) {
      setdiff(current, clicked) 
    } else {
      c(current, clicked)
    }
    updateSelectizeInput(session, "neighborhoods", selected = new_selection)
  })
  observe({
    if (isTRUE(input$show_points)) {
      pts <- filtered_listings() %>%
        filter(has_price, !is.na(latitude), !is.na(longitude)) %>%
        mutate(point_color = unname(borough_colors[as.character(borough)]))
      
      if (nrow(pts) > 5000) pts <- pts %>% slice_sample(n = 5000)
      
      leafletProxy("map") %>%
        clearGroup("points") %>%
        addCircleMarkers(
          data = pts,
          lng = ~longitude, lat = ~latitude,
          radius = 3, fillOpacity = 0.6, stroke = FALSE,
          color = ~borough_colors[as.character(borough)],
          group = "points",
          label = ~paste0(name, " — ", fmt_dollar(price_numeric)),
          options = pathOptions(pane = "markerPane")
        )
    } else {
      leafletProxy("map") %>% clearGroup("points")
    }
  })
  
  explore_col <- function(label) {
    if (is.null(label) || label == "") return(NULL)
    explore_vars[[label]]$col
  }
  
  output$explore_title <- renderText({
    if (input$explore_y == "" || input$explore_y == input$explore_x)
      paste("Distribution of", input$explore_x)
    else
      paste(input$explore_y, "vs.", input$explore_x)
  })
  
  output$explore_plot <- renderPlot({
    df <- filtered_listings()
    
    validate(need(nrow(df) > 0, "No listings match the current filters."))
    
    x_col <- explore_col(input$explore_x)
    y_col <- explore_col(input$explore_y)
    
    validate(need(!is.null(x_col), "Pick an X variable."))
    
    pick_plot(
      df,
      x = x_col,
      y = y_col,
      x_label = input$explore_x,                  
      y_label = if (input$explore_y == "") NULL else input$explore_y,
      log_x = input$explore_log_x,
      log_y = input$explore_log_y
    )
  })
  
  model_data <- reactive({
    df <- filtered_listings() %>% filter(has_price)
    
    validate(need(nrow(df) > 100,
                  sprintf("Only %d priced listings in the current filter (need >100). Loosen the filters.",
                          nrow(df))))
    
    validate(need(length(input$model_predictors) > 0,
                  "Select at least one predictor."))
    
    cols <- c(input$model_response, input$model_predictors)
    df <- df %>% select(all_of(cols)) %>% drop_na()
    
    validate(need(nrow(df) > 50,
                  sprintf("Only %d listings have non-missing values for all selected predictors.",
                          nrow(df))))
    
    predictor_cols <- intersect(input$model_predictors, names(df))
    varying <- vapply(predictor_cols, function(c) {
      n_distinct(df[[c]], na.rm = TRUE) > 1
    }, logical(1))
    
    constant_predictors <- predictor_cols[!varying]
    validate(need(length(constant_predictors) == 0,
                  sprintf("Predictor(s) have only one value in this slice: %s. Remove them or change the filter.",
                          paste(constant_predictors, collapse = ", "))))
    
    df
  })
  

  fitted_model <- reactive({
    df <- model_data()
    
    validate(need(nrow(df) > length(input$model_predictors) + 5,
                  "Not enough rows after dropping NAs to fit the model."))
    
    rhs <- paste(input$model_predictors, collapse = " + ")
    formula_str <- paste(input$model_response, "~", rhs)
    fmla <- as.formula(formula_str)
    
    list(
      fit = lm(fmla, data = df),
      formula = formula_str,
      response = input$model_response,
      n = nrow(df),
      data = df
    )
  })
  
  output$model_coef_table <- renderDT({
    m <- fitted_model()
    tidy(m$fit, conf.int = TRUE) %>%
      mutate(across(where(is.numeric), ~ round(.x, 4))) %>%
      datatable(options = list(pageLength = 15, dom = "t"),
                    rownames = FALSE)
  })
  
  output$model_fit_stats <- renderUI({
    m <- fitted_model()
    g <- glance(m$fit)
    
    resp_label <- if (m$response == "log_price") "log(Price)" else "Price ($/night)"
    
    tagList(
      p(strong("Response: "), resp_label),
      p(strong("Predictors: "),
        paste(input$model_predictors, collapse = ", ")),
      p(strong("N (after dropping NAs): "), fmt_int(m$n)),
      hr(),
      p(strong("R²: "),         round(g$r.squared, 4)),
      p(strong("Adjusted R²: "), round(g$adj.r.squared, 4)),
      p(strong("Residual SE: "), round(g$sigma, 4),
        tags$small(class = "text-muted",
                   sprintf(" (on %s scale)", resp_label))),
      p(strong("F-statistic: "), round(g$statistic, 1),
        " on ", g$df, " and ", g$df.residual, " DF, p = ",
        format.pval(g$p.value, digits = 3))
    )
  })
  
  output$model_resid_plot <- renderPlot({
    m <- fitted_model()
    tibble(fitted = fitted(m$fit), residual = residuals(m$fit)) %>%
      ggplot(aes(fitted, residual)) +
      geom_point(alpha = 0.2, color = pal_categorical[1]) +
      geom_hline(yintercept = 0, color = "grey40", linetype = "dashed") +
      geom_smooth(method = "loess", se = FALSE,
                  color = pal_categorical[2], linewidth = 1) +
      labs(x = "Fitted values", y = "Residuals",
           title = "Residuals vs. fitted") +
      theme_app
  })
  
  output$model_qq_plot <- renderPlot({
    m <- fitted_model()
    tibble(residual = residuals(m$fit)) %>%
      ggplot(aes(sample = residual)) +
      stat_qq(alpha = 0.3, color = pal_categorical[1]) +
      stat_qq_line(color = pal_categorical[2], linewidth = 1) +
      labs(x = "Theoretical quantiles", y = "Sample quantiles",
           title = "Normal QQ-plot of residuals") +
      theme_app
  })
  
  cv_results_data <- eventReactive(input$run_cv, {
    m <- fitted_model()
    withProgress(message = "Cross-validating", value = 0, {
      run_kfold_cv(
        data = m$data,
        formula = as.formula(m$formula),
        k = input$cv_folds,
        seed = app_seed,
        on_progress = function(frac, msg) {
          setProgress(frac, detail = msg)
        }
      )
    })
  })
  
  output$cv_results <- renderUI({
    res <- cv_results_data()
    m <- fitted_model()
    resp_label <- if (m$response == "log_price") "log(Price)" else "Price ($/night)"
    
    tagList(
      p(strong("Folds: "), input$cv_folds),
      p(strong("Mean RMSE (held-out): "), round(res$mean_rmse, 4),
        tags$small(class = "text-muted",
                   sprintf(" on %s scale", resp_label))),
      p(strong("SD across folds: "), round(res$sd_rmse, 4)),
      hr(),
      h6("Per-fold RMSE"),
      plotOutput("cv_fold_plot", height = "200px")
    )
  })
  
  output$cv_fold_plot <- renderPlot({
    res <- cv_results_data()
    tibble(fold = seq_along(res$rmses), rmse = res$rmses) %>%
      ggplot(aes(fold, rmse)) +
      geom_col(fill = pal_categorical[1], alpha = 0.85) +
      geom_hline(yintercept = res$mean_rmse, linetype = "dashed",
                 color = pal_categorical[2]) +
      labs(x = "Fold", y = "RMSE") +
      theme_app
  })
  
  bootstrap_results <- eventReactive(input$run_boot, {
    m <- fitted_model()
    withProgress(message = "Bootstrapping", value = 0, {
      run_bootstrap(
        data = m$data, formula = as.formula(m$formula),
        B = input$boot_reps, seed = app_seed,
        on_progress = function(frac, msg) setProgress(frac, detail = msg)
      )
    })
  })
  
  observe({
    bc <- bootstrap_results()
    updateSelectInput(session, "boot_focus_coef",
                      choices = colnames(bc),
                      selected = if (length(input$boot_focus_coef) == 0)
                        colnames(bc)[2] else input$boot_focus_coef)
  })
  
  output$boot_se_table <- renderDT({
    m <- fitted_model()
    bc <- bootstrap_results()
    
    lm_summary <- summary(m$fit)$coefficients
    comparison <- tibble(
      term = rownames(lm_summary),
      estimate = round(lm_summary[, "Estimate"],   4),
      se_lm = round(lm_summary[, "Std. Error"], 4),
      se_boot = round(apply(bc, 2, sd, na.rm = TRUE), 4),
      ci_low = round(apply(bc, 2, quantile, 0.025, na.rm = TRUE), 4),
      ci_high = round(apply(bc, 2, quantile, 0.975, na.rm = TRUE), 4)
    ) %>%
      mutate(ratio = round(se_boot / se_lm, 2))
    
    datatable(comparison, options = list(pageLength = 15, dom = "t"),
                  rownames = FALSE,
                  colnames = c("Term", "Estimate", "lm() SE", "Boot SE",
                               "Boot 2.5%", "Boot 97.5%", "Ratio"))
  })
  
  output$boot_hist <- renderPlot({
    bc <- bootstrap_results()
    req(input$boot_focus_coef %in% colnames(bc))
    
    values <- bc[, input$boot_focus_coef]
    m  <- fitted_model()
    est <- coef(m$fit)[input$boot_focus_coef]
    ci  <- quantile(values, c(0.025, 0.975), na.rm = TRUE)
    
    tibble(value = values) %>%
      ggplot(aes(value)) +
      geom_histogram(bins = 30, fill = pal_categorical[1], alpha = 0.85,
                     color = "white") +
      geom_vline(xintercept = est, color = pal_categorical[2],
                 linewidth = 1) +
      geom_vline(xintercept = ci, color = pal_categorical[2],
                 linetype = "dashed") +
      labs(x = input$boot_focus_coef,
           y = "Frequency",
           title = sprintf("Bootstrap distribution: %s", input$boot_focus_coef),
           subtitle = sprintf("Estimate = %.4f, 95%% CI = [%.4f, %.4f]",
                              est, ci[1], ci[2])) +
      theme_app
  })
  
  host_aggregates <- reactive({
    df <- filtered_listings()
    
    validate(need(nrow(df) > 0,
                  "No listings match the current filters."))
    
    agg <- df %>%
      group_by(host_id, host_name) %>%
      summarise(
        n_listings = n(),
        n_reviews = sum(number_of_reviews, na.rm = TRUE),
        revenue = sum(estimated_revenue_l365d, na.rm = TRUE),
        boroughs = paste(sort(unique(as.character(borough))), collapse = ", "),
        n_boroughs = n_distinct(borough, na.rm = TRUE),
        modal_room = names(sort(table(room_type), decreasing = TRUE))[1],
        .groups = "drop"
      ) %>%
      arrange(desc(n_listings))
    
    agg
  })
  

  host_metric_values <- reactive({
    agg <- host_aggregates()
    switch(input$host_metric,
           listings = agg$n_listings,
           reviews = agg$n_reviews,
           revenue = agg$revenue
    )
  })
  
  host_metric_label <- reactive({
    switch(input$host_metric,
           listings = "listings",
           reviews = "reviews",
           revenue = "estimated revenue"
    )
  })
  
  host_top_share <- function(values, pct) {
    values <- sort(values[!is.na(values) & values > 0], decreasing = TRUE)
    if (length(values) == 0) return(NA_real_)
    k <- max(1, ceiling(length(values) * pct / 100))
    sum(values[seq_len(k)]) / sum(values)
  }
  
  output$host_top1  <- renderText({ fmt_pct(host_top_share(host_metric_values(), 1)) })
  output$host_top5  <- renderText({ fmt_pct(host_top_share(host_metric_values(), 5)) })
  output$host_top10 <- renderText({ fmt_pct(host_top_share(host_metric_values(), 10)) })
  
  output$host_lorenz_title <- renderText({
    paste("Lorenz curve:", host_metric_label())
  })
  
  output$host_lorenz_plot <- renderPlot({
    values <- host_metric_values()
    validate(need(length(values) > 0 && sum(values) > 0,
                  "No data for the chosen metric in this filter."))
    
    vals <- sort(values[!is.na(values) & values > 0])
    n <- length(vals)
    
    curve_df <- tibble(
      pct_hosts = c(0, seq_len(n) / n),
      pct_value = c(0, cumsum(vals) / sum(vals))
    )
    
    marker_df <- tibble(
      pct = c(0.99, 0.95, 0.90),
      label = c("Top 1%", "Top 5%", "Top 10%")
    ) %>%
      mutate(
        pct_value = approx(curve_df$pct_hosts, curve_df$pct_value, xout = pct)$y,
        share_top = 1 - pct_value
      )
    
    ggplot(curve_df, aes(pct_hosts, pct_value)) +
      geom_abline(slope = 1, intercept = 0, linetype = "dashed",
                  color = "grey60") +
      geom_line(color = pal_categorical[1], linewidth = 1.2) +
      geom_point(data = marker_df, aes(x = pct, y = pct_value),
                 color = pal_categorical[2], size = 3) +
      geom_text(data = marker_df,
                aes(x = pct, y = pct_value,
                    label = sprintf("%s -> %.0f%%", label, share_top * 100)),
                hjust = 1.05, vjust = -0.5, size = 4) +
      scale_x_continuous(labels = label_percent(),
                         breaks = seq(0, 1, 0.2)) +
      scale_y_continuous(labels = label_percent(),
                         breaks = seq(0, 1, 0.2)) +
      labs(
        x = "Cumulative share of hosts",
        y = sprintf("Cumulative share of %s", host_metric_label()),
      ) +
      coord_equal() +
      theme_app
  })
  
  output$host_top_table <- renderDT({
    agg <- host_aggregates()
    metric_col <- switch(input$host_metric,
                         listings = "n_listings",
                         reviews = "n_reviews",
                         revenue = "revenue")
    
    tbl <- agg %>%
      arrange(desc(.data[[metric_col]])) %>%
      head(50) %>%
      transmute(Host = ifelse(is.na(host_name) | host_name == "", as.character(host_id), host_name),
                `Host ID` = as.character(host_id),
                Listings = n_listings,
                Reviews = n_reviews,
                `Est. revenue` = revenue,
                `Modal room` = modal_room,
                Boroughs = boroughs
      )
    
    sort_col <- switch(input$host_metric,
                       listings = 2,
                       reviews = 3,
                       revenue = 4)
    
    datatable(
      tbl,
      rownames = FALSE,
      options = list(
        pageLength = 10,
        dom = "tip",
        order = list(list(sort_col, "desc"))
      )
    ) %>%
      formatCurrency("Est. revenue", currency = "$", digits = 0) %>%
      formatRound(c("Listings", "Reviews"), digits = 0, mark = ",")
  })
  
  output$host_type_price <- renderPlot({
    filtered_listings() %>%
      filter(has_price) %>%
      ggplot(aes(host_type, price_numeric, fill = host_type)) +
      geom_boxplot(alpha = 0.85, outlier.alpha = 0.2, outlier.size = 0.5,
                   show.legend = FALSE) +
      scale_fill_manual(values = pal_categorical[c(1, 4, 2)]) +
      scale_y_log10(labels = fmt_dollar) +
      labs(x = NULL, y = "Nightly price (log scale)",
           title = "Price by host type") +
      theme_app
  })
  
  output$host_type_room <- renderPlot({
    filtered_listings() %>%
      count(host_type, room_type) %>%
      group_by(host_type) %>%
      mutate(share = n / sum(n)) %>%
      ggplot(aes(host_type, share, fill = room_type)) +
      geom_col() +
      scale_fill_manual(values = pal_categorical) +
      scale_y_continuous(labels = label_percent()) +
      labs(x = NULL, y = "Share of listings",
           title = "Room-type mix by host type", fill = "Room type") +
      theme_app
  })
  
  output$host_type_borough <- renderPlot({
    filtered_listings() %>%
      count(host_type, borough) %>%
      group_by(host_type) %>%
      mutate(share = n / sum(n)) %>%
      ggplot(aes(host_type, share, fill = borough)) +
      geom_col() +
      scale_fill_manual(values = pal_categorical) +
      scale_y_continuous(labels = label_percent()) +
      labs(x = NULL, y = "Share of listings",
           title = "Borough mix by host type", fill = "Borough") +
      theme_app
  })
  
  output$host_type_review <- renderPlot({
    filtered_listings() %>%
      filter(!is.na(review_scores_rating)) %>%
      ggplot(aes(host_type, review_scores_rating, fill = host_type)) +
      geom_boxplot(alpha = 0.85, outlier.alpha = 0.2, outlier.size = 0.5,
                   show.legend = FALSE) +
      scale_fill_manual(values = pal_categorical[c(1, 4, 2)]) +
      coord_cartesian(ylim = c(3, 5)) +    # zoom to typical range
      labs(x = NULL, y = "Review score (overall)",
           title = "Review score by host type") +
      theme_app
  })
  
  common_amenities <- amenities_list %>%
    count(amenity, sort = TRUE) %>%
    filter(n >= 50) %>%
    pull(amenity)
  
  observe({
    updateSelectInput(session, "amenity_pick",
                      choices = common_amenities,
                      selected = if ("Pool" %in% common_amenities) "Pool"
                      else common_amenities[1])
  })
  
  output$amenity_top_plot <- renderPlot({
    filtered_ids <- filtered_listings()$listing_id
    
    validate(need(length(filtered_ids) > 0, "No listings match the current filters."))
    
    top_amenities <- amenities_list %>%
      filter(listing_id %in% filtered_ids) %>%
      count(amenity, sort = TRUE) %>%
      head(25)
    
    total_listings <- length(filtered_ids)
    
    ggplot(top_amenities,
           aes(x = n,
               y = forcats::fct_reorder(amenity, n))) +
      geom_col(fill = pal_categorical[1], alpha = 0.85) +
      geom_text(aes(label = label_comma(accuracy = 1)(n)),
                hjust = -0.15, size = 3.5, color = "grey30") +
      scale_x_continuous(labels = label_comma(),
                         expand = expansion(mult = c(0, 0.15))) +
      labs(
        x = "Number of listings",
        y = NULL,
        title = "25 most common amenities",
        subtitle = sprintf("Across %s listings in the current filter",
                           fmt_int(total_listings))
      ) +
      theme_app +
      theme(panel.grid.major.y = element_blank())
  })
  
  amenity_slice <- reactive({
    df <- filtered_listings() %>% filter(has_price)
    
    validate(need(nrow(df) > 10, sprintf("Only %d priced listings in the current filter.", nrow(df))))
    
    ids_with_amenity <- amenities_list %>%
      filter(amenity == input$amenity_pick) %>%
      pull(listing_id) %>%
      unique()
    
    df %>%
      mutate(has_amenity = listing_id %in% ids_with_amenity)
  })
  
  output$amenity_compare_title <- renderText({
    sprintf("Median nightly price by '%s'", input$amenity_pick)
  })
  
  output$amenity_compare_plot <- renderPlot({
    df <- amenity_slice()
    
    validate(need(any(df$has_amenity) && any(!df$has_amenity), sprintf("In this filter, all (or none) of the listings have '%s'. Loosen the filters.", input$amenity_pick)))
    
    summary_df <- df %>%
      mutate(group = factor(
        ifelse(has_amenity,
               sprintf("With '%s'",   input$amenity_pick),
               sprintf("Without '%s'", input$amenity_pick)),
        levels = c(sprintf("Without '%s'", input$amenity_pick),
                   sprintf("With '%s'",   input$amenity_pick))
      )) %>%
      group_by(group) %>%
      summarise(
        median_price = median(price_numeric, na.rm = TRUE),
        n = n(),
        .groups = "drop"
      )
    
    ggplot(summary_df, aes(group, median_price, fill = group)) +
      geom_col(alpha = 0.85, show.legend = FALSE, width = 0.6) +
      geom_text(aes(label = sprintf("%s\n(n = %s)",
                                    fmt_dollar(median_price),
                                    fmt_int(n))),
                vjust = -0.4, size = 4.5) +
      scale_fill_manual(values = pal_categorical[c(1, 2)]) +
      scale_y_continuous(labels = fmt_dollar,
                         expand = expansion(mult = c(0, 0.18))) +
      labs(x = NULL, y = "Median nightly price") +
      theme_app +
      theme(panel.grid.major.x = element_blank())
  })
  
  output$amenity_compare_stats <- renderUI({
    df <- amenity_slice()
    
    med_with <- median(df$price_numeric[df$has_amenity],  na.rm = TRUE)
    med_without <- median(df$price_numeric[!df$has_amenity], na.rm = TRUE)
    diff <- med_with - med_without
    diff_pct <- if (!is.na(med_without) && med_without > 0)
      (med_with - med_without) / med_without
    else NA_real_
    
    tagList(
      h6("Numerical summary"),
      p(strong("With '", input$amenity_pick, "': "),
        if (is.na(med_with))    "—" else fmt_dollar(med_with)),
      p(strong("Without '", input$amenity_pick, "': "),
        if (is.na(med_without)) "—" else fmt_dollar(med_without)),
      hr(),
      p(strong("Difference: "),
        if (is.na(diff)) "—" else fmt_dollar(diff),
        if (!is.na(diff_pct)) sprintf(" (%.0f%%)", 100 * diff_pct))
    )
  })
}

shinyApp(ui, server)