# FAO Crops & Livestock Production Interactive Dashboard
# English Version
# Version: 2.3
# Last Updated: 2025

# ============================================================================
# 1. Load Required Packages
# ============================================================================
library(shiny)
library(tidyverse)
library(janitor)
library(scales)
library(glue)
library(plotly)
library(DT)

# ============================================================================
# 2. Data Loading and Processing Functions
# ============================================================================

# Safe CSV reading function
read_csv_safely <- function(path) {
  readr::read_csv(path, show_col_types = FALSE, progress = FALSE, guess_max = 200000) |>
    janitor::clean_names()
}

# Pivot years function
pivot_fao_years <- function(df) {
  year_cols <- names(df)[str_detect(names(df), "^y\\d{4}$")]
  if (length(year_cols) == 0) {
    stop("No year columns found (format: y1961..y2023)")
  }
  df |>
    pivot_longer(
      cols = all_of(year_cols),
      names_to = "year",
      values_to = "value"
    ) |>
    mutate(year = as.integer(str_remove(year, "^y")))
}

# ============================================================================
# 3. Data Loading
# ============================================================================

cat("Loading FAO data...\n")

# Data file paths
path_noflag <- "Production_Crops_Livestock_E_All_Data_NOFLAG.csv"
path_area <- "Production_Crops_Livestock_E_AreaCodes.csv"
path_elem <- "Production_Crops_Livestock_E_Elements.csv"
path_item <- "Production_Crops_Livestock_E_ItemCodes.csv"

# Check if file exists
if (!file.exists(path_noflag)) {
  stop("Data file not found: ", path_noflag)
}

# Read data
raw <- read_csv_safely(path_noflag)
cat("Raw data columns:", paste(names(raw)[1:5], collapse = ", "), "...\n")
cat("Note: Main data file contains complete area, item, element, unit information\n")

# Pivot to long format
noflag_long <- pivot_fao_years(raw) |>
  mutate(
    area_code = as.character(area_code),
    item_code = as.character(item_code),
    element_code = as.character(element_code)
  )

# Main dataset - use directly without additional mapping
df <- noflag_long |>
  relocate(area, item, element, unit, .after = area_code)

# Define key elements
prod_keys <- c("production", "production quantity")
area_keys <- c("area harvested", "harvested area")
yield_keys <- c("yield", "tonnes per hectare")

# Basic statistics
year_range <- range(df$year, na.rm = TRUE)

# Get all unique units (for indicator selection)
unit_list <- sort(unique(df$unit))

# Create valid area-item-unit combination map (only includes combinations with actual data)
valid_combinations <- df |>
  filter(!is.na(value)) |>
  select(area, item, unit) |>
  distinct()

# Initial lists (for first load)
country_list <- sort(unique(valid_combinations$area))
item_list <- sort(unique(valid_combinations$item))

# Define common countries and items (for default selection - based on user screenshot)
# User specified default countries: China, India, USA, France, UK
common_countries <- c("China", "India", "United States of America", "France", "United Kingdom of Great Britain and Northern Ireland")

# Define common items by unit type
# Note: Must match item types to actual unit types in data
common_items_by_unit <- list(
  # Production unit (t = tonnes): User specified default crops
  # Maize, Sugar cane, Wheat, Rice, Potatoes
  "t" = c("Maize (corn)", "Sugar cane", "Wheat", "Rice", "Potatoes"),
  # Animal count units: Livestock
  "1000 An" = c("Cattle", "Chickens", "Pigs", "Sheep"),
  "An" = c("Cattle", "Chickens", "Pigs", "Sheep"),
  "1000 Head" = c("Cattle", "Pigs", "Sheep", "Goats"),
  # Area unit: Major crops
  "ha" = c("Wheat", "Maize (corn)", "Rice", "Soya beans"),
  # Yield unit: Major crops
  "kg/ha" = c("Wheat", "Maize (corn)", "Rice", "Soya beans"),
  "hg/ha" = c("Wheat", "Maize (corn)", "Rice", "Soya beans")
)

# Default unit: Prefer production unit (tonnes/t) to reflect report's core data
preferred_units <- c("t", "tonnes")
default_unit <- if (any(preferred_units %in% unit_list)) {
  preferred_units[which(preferred_units %in% unit_list)[1]]
} else {
  unit_list[1]
}

# Default to production data items (User specified 5 crops)
first_unit <- default_unit
common_items <- if (first_unit %in% names(common_items_by_unit)) {
  common_items_by_unit[[first_unit]]
} else {
  # If unit not in predefined list, use user specified 5 crops
  c("Maize (corn)", "Sugar cane", "Wheat", "Rice", "Potatoes")
}

# Ensure default selections are in valid lists
default_countries <- intersect(common_countries, country_list)
default_items <- intersect(common_items, item_list)

# If default selections are less than 5 (user specified 5), supplement with other options
if (length(default_countries) < 5) {
  additional_countries <- setdiff(country_list, default_countries)
  default_countries <- c(default_countries, head(additional_countries, 5 - length(default_countries)))
}

if (length(default_items) < 5) {
  additional_items <- setdiff(item_list, default_items)
  default_items <- c(default_items, head(additional_items, 5 - length(default_items)))
}

# Data statistics
cat("Data loading complete!\n")
cat(glue("Year range: {year_range[1]} - {year_range[2]}\n"))
cat(glue("Countries/Regions: {length(country_list)}\n"))
cat(glue("Items: {length(item_list)}\n"))
cat(glue("Unit types: {length(unit_list)}\n"))
cat(glue("Valid combinations: {format(nrow(valid_combinations), big.mark = ',')}\n"))
cat("\n=== Default Selections (Based on FAO Analysis Report) ===\n")
cat(glue("Default countries: {paste(default_countries, collapse = ', ')}\n"))
cat(glue("Default crops: {paste(default_items, collapse = ', ')}\n"))

# Missing values statistics
total_obs <- nrow(df)
missing_obs <- sum(is.na(df$value))
missing_rate <- round(missing_obs / total_obs * 100, 2)
cat(glue("Total observations: {format(total_obs, big.mark = ',')}\n"))
cat(glue("Missing values: {format(missing_obs, big.mark = ',')} ({missing_rate}%)\n"))
cat(glue("Valid data: {format(total_obs - missing_obs, big.mark = ',')} ({100 - missing_rate}%)\n"))

# ============================================================================
# 4. Custom Theme
# ============================================================================

custom_theme <- function() {
  theme_minimal(base_size = 12) +
    theme(
      plot.title = element_text(face = "bold", size = 14, hjust = 0.5),
      plot.subtitle = element_text(size = 11, hjust = 0.5, color = "gray30"),
      legend.position = "bottom",
      panel.grid.minor = element_blank(),
      panel.grid.major = element_line(color = "gray90"),
      axis.text = element_text(color = "gray30"),
      axis.title = element_text(face = "bold")
    )
}

# ============================================================================
# 5. UI Definition
# ============================================================================

ui <- fluidPage(
  # Application title
  titlePanel(
    div(
      style = "background: linear-gradient(135deg, #2ecc71 0%, #27ae60 100%); 
               padding: 20px; 
               border-radius: 10px; 
               box-shadow: 0 4px 6px rgba(0,0,0,0.1);
               margin-bottom: 20px;",
      h2("🌾 FAO Crop & Livestock Production Analysis Dashboard", 
         style = "color: white; 
                  margin: 0; 
                  text-shadow: 2px 2px 4px rgba(0,0,0,0.2);
                  font-weight: bold;"),
      p("Global Agricultural Production Data Interactive Visualization Platform | Mangzhong Festival · Agricultural Harvest", 
        style = "color: #e8f5e9; 
                 font-size: 14px; 
                 margin: 5px 0 0 0;")
    )
  ),
  
  # Theme styles - Green agriculture theme
  tags$head(
    tags$style(HTML("
      /* Global background - Light green gradient */
      body {
        background: linear-gradient(to bottom, #f1f8e9 0%, #e8f5e9 100%);
        font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
      }
      
      /* Main container */
      .container-fluid {
        background-color: rgba(255, 255, 255, 0.95);
        border-radius: 10px;
        padding: 20px;
        box-shadow: 0 4px 6px rgba(0,0,0,0.1);
      }
      
      /* Sidebar styles */
      .well {
        background: linear-gradient(135deg, #ffffff 0%, #f1f8e9 100%);
        border: 2px solid #81c784;
        border-radius: 10px;
        box-shadow: 0 2px 4px rgba(0,0,0,0.05);
      }
      
      .well h4 {
        color: #2e7d32;
        font-weight: bold;
        border-bottom: 2px solid #81c784;
        padding-bottom: 10px;
        margin-bottom: 15px;
      }
      
      /* Tab panels - pills style */
      .nav-pills > li > a {
        background-color: #e8f5e9;
        color: #2e7d32;
        border-radius: 20px;
        margin: 2px;
        transition: all 0.3s ease;
      }
      
      .nav-pills > li > a:hover {
        background-color: #c8e6c9;
        transform: translateY(-2px);
        box-shadow: 0 2px 4px rgba(0,0,0,0.1);
      }
      
      .nav-pills > li.active > a,
      .nav-pills > li.active > a:hover,
      .nav-pills > li.active > a:focus {
        background: linear-gradient(135deg, #66bb6a 0%, #43a047 100%);
        color: white;
        font-weight: bold;
        box-shadow: 0 4px 6px rgba(0,0,0,0.2);
      }
      
      /* Input labels */
      label {
        color: #2e7d32;
        font-weight: 600;
      }
      
      /* Input fields */
      .form-control {
        border: 2px solid #c8e6c9;
        border-radius: 8px;
        transition: all 0.3s ease;
      }
      
      .form-control:focus {
        border-color: #66bb6a;
        box-shadow: 0 0 0 0.2rem rgba(102, 187, 106, 0.25);
      }
      
      /* Slider */
      .irs-bar,
      .irs-bar-edge,
      .irs-single {
        background: linear-gradient(135deg, #66bb6a 0%, #43a047 100%);
      }
      
      .irs-from, .irs-to, .irs-single {
        background: #43a047;
      }
      
      /* Checkboxes */
      .checkbox input[type='checkbox']:checked + span:before {
        background-color: #66bb6a;
        border-color: #43a047;
      }
      
      /* Download buttons */
      .btn-default {
        background: linear-gradient(135deg, #66bb6a 0%, #43a047 100%);
        color: white;
        border: none;
        border-radius: 20px;
        padding: 8px 20px;
        font-weight: bold;
        transition: all 0.3s ease;
        box-shadow: 0 2px 4px rgba(0,0,0,0.1);
      }
      
      .btn-default:hover {
        background: linear-gradient(135deg, #43a047 0%, #2e7d32 100%);
        transform: translateY(-2px);
        box-shadow: 0 4px 6px rgba(0,0,0,0.2);
      }
      
      /* Data tables */
      .dataTables_wrapper .dataTables_length,
      .dataTables_wrapper .dataTables_filter,
      .dataTables_wrapper .dataTables_info,
      .dataTables_wrapper .dataTables_processing,
      .dataTables_wrapper .dataTables_paginate {
        color: #2e7d32;
      }
      
      table.dataTable thead {
        background: linear-gradient(135deg, #66bb6a 0%, #43a047 100%);
        color: white;
      }
      
      table.dataTable tbody tr:hover {
        background-color: #e8f5e9 !important;
      }
      
      /* Plotly plots */
      .plotly {
        border-radius: 10px;
        box-shadow: 0 2px 4px rgba(0,0,0,0.05);
      }
      
      /* Info boxes */
      .info-box {
        background: linear-gradient(135deg, #e8f5e9 0%, #c8e6c9 100%);
        border-left: 4px solid #43a047;
        padding: 15px;
        border-radius: 8px;
        margin: 10px 0;
      }
      
      /* Error messages */
      .shiny-output-error {
        color: #d32f2f;
        background-color: #ffebee;
        border-left: 4px solid #d32f2f;
        padding: 10px;
        border-radius: 4px;
      }
      
      /* Section dividers */
      hr {
        border-top: 2px solid #81c784;
        margin: 20px 0;
      }
      
      /* H3 headings */
      h3 {
        color: #2e7d32;
        font-weight: bold;
        border-bottom: 2px solid #81c784;
        padding-bottom: 8px;
        margin-top: 20px;
      }
      
      /* Sidebar section cards */
      .sidebar-card {
        background: linear-gradient(135deg, #ffffff 0%, #f1f8e9 100%);
        border: 1px solid #c8e6c9;
        border-radius: 8px;
        padding: 15px;
        margin-bottom: 15px;
        box-shadow: 0 1px 3px rgba(0,0,0,0.05);
      }
      
      .sidebar-card-title {
        color: #2e7d32;
        font-weight: bold;
        font-size: 14px;
        margin-bottom: 10px;
        padding-bottom: 8px;
        border-bottom: 1px solid #c8e6c9;
      }
    "))
  ),
  
  # Sidebar layout
  sidebarLayout(
    # Sidebar panel
    sidebarPanel(
      width = 3,
      
      div(class = "sidebar-card",
          div(class = "sidebar-card-title", "🌱 Data Filters"),
          
          # Year selection
          sliderInput(
            "year_range", 
            "Year Range", 
            min = year_range[1], 
            max = year_range[2],
            value = c(max(year_range[1], year_range[2] - 10), year_range[2]),
            step = 1,
            sep = ""
          ),
          
          # Country selection
          # Default to user specified 5 countries
          selectInput(
            "countries", 
            "Select Countries/Regions",
            choices = country_list,
            selected = head(default_countries, 5),
            multiple = TRUE
          ),
          
          # Item selection
          # Default to user specified 5 crops
          selectInput(
            "items", 
            "Select Items",
            choices = item_list,
            selected = head(default_items, 5),
            multiple = TRUE
          ),
          
          # Unit selection (indicator type)
          # Default to production unit to reflect report's core data
          selectInput(
            "unit_type", 
            "Select Unit (Indicator Type)",
            choices = unit_list,
            selected = default_unit)
      ),
      
      div(class = "sidebar-card",
          div(class = "sidebar-card-title", "⚙️ Display Options"),
          
          # Display options
          checkboxInput("show_trend", "Show Trend Line", value = TRUE),
          checkboxInput("log_scale", "Logarithmic Scale", value = FALSE)
      ),
      
      hr(),
      
      # Download buttons
      downloadButton("download_plot", "📥 Download Chart"),
      br(), br(),
      downloadButton("download_data", "📥 Download Data")
    ),
    
    # Main panel
    mainPanel(
      width = 9,
      
      tabsetPanel(
        id = "main_tabs",
        type = "pills",
        
        # Overview page
        tabPanel("🌾 Overview",
                 br(),
                 fluidRow(
                   column(6, plotlyOutput("overview_plot1", height = "400px")),
                   column(6, plotlyOutput("overview_plot2", height = "400px"))
                 ),
                 br(),
                 fluidRow(
                   column(12, DT::dataTableOutput("overview_table"))
                 )
        ),
        
        # Trend analysis
        tabPanel("📈 Trend Analysis",
                 br(),
                 plotlyOutput("trend_plot", height = "500px"),
                 br(),
                 DT::dataTableOutput("trend_table")
        ),
        
        # Structure analysis
        tabPanel("🥧 Structure Analysis",
                 br(),
                 fluidRow(
                   column(6, plotlyOutput("structure_plot1", height = "400px")),
                   column(6, plotlyOutput("structure_plot2", height = "400px"))
                 ),
                 br(),
                 DT::dataTableOutput("structure_table")
        ),
        
        # Data quality
        tabPanel("✅ Data Quality",
                 br(),
                 plotlyOutput("quality_plot", height = "400px"),
                 br(),
                 DT::dataTableOutput("quality_table")
        ),
        
        # Dataset Overview (New)
        tabPanel("📋 Dataset Overview",
                 br(),
                 fluidRow(
                   column(12,
                          div(class = "info-box",
                              h4("📊 Dataset Basic Information"),
                              p(strong("Data Source:"), "FAO Official Statistics (FAOSTAT Production: Crops & Livestock)"),
                              p(strong("Time Span:"), textOutput("dataset_time_span", inline = TRUE)),
                              p(strong("Geographic Coverage:"), textOutput("dataset_geo_coverage", inline = TRUE)),
                              p(strong("Total Observations:"), textOutput("dataset_total_obs", inline = TRUE)),
                              p(strong("Valid Data:"), textOutput("dataset_valid_obs", inline = TRUE))
                          )
                   )
                 ),
                 br(),
          fluidRow(
            column(12, 
                   h4("📦 Item Composition by Unit"),
                   plotlyOutput("unit_composition_plot", height = "400px")
            )
          ),
          br(),
          fluidRow(
            column(12,
                   h4("📈 Production Statistics by Unit"),
                   DT::dataTableOutput("unit_stats_table")
            )
          ),
                 br(),
                 fluidRow(
                   column(12,
                          h4("🌾 Main Crops/Livestock Products (by Unit)"),
                          DT::dataTableOutput("items_by_unit_table")
                   )
                 ),
                 br(),
                 fluidRow(
                   column(6,
                          h4("🌍 Regional Coverage"),
                          plotlyOutput("region_coverage_plot", height = "350px")
                   ),
                   column(6,
                          h4("📊 Data Volume Distribution (by Year)"),
                          plotlyOutput("data_volume_plot", height = "350px")
                   )
                 )
        ),
        
        # Data browser
        tabPanel("📊 Data Browser",
                 br(),
                 DT::dataTableOutput("data_table")
        ),
        
        # About
        tabPanel("ℹ️ About",
                 br(),
                 div(
                   style = "max-width: 800px; margin: auto;",
                   h3("FAO Crop & Livestock Production Analysis Dashboard", style = "color: #27ae60;"),
                   p("This application provides interactive exploration and visualization of FAO crop and livestock production data."),
                   h4("Features"),
                   tags$ul(
                     tags$li("Overview: Key indicators and global trends"),
                     tags$li("Trend Analysis: Time series comparison and growth rate analysis"),
                     tags$li("Structure Analysis: Country and item distribution"),
                     tags$li("Data Quality: Completeness analysis"),
                     tags$li("Data Browser: Detailed data table")
                   ),
                   h4("Data Source"),
                   p("FAO official statistics, 1961-2023 time series, 200+ countries/regions worldwide, 1000+ crop and livestock items."),
                   h4("Technology Stack"),
                   p("R + Shiny + ggplot2 + plotly + DT"),
                   hr(),
                   p("© 2025 FAO Crops & Livestock Analysis Project")
                 )
        )
      )
    )
  )
)

# ============================================================================
# 6. Server Logic
# ============================================================================

server <- function(input, output, session) {
  
  # Valid combinations filtered by selected unit
  valid_by_unit <- reactive({
    req(input$unit_type)
    valid_combinations |> filter(unit == input$unit_type)
  })
  
  # Dynamic update: Update available countries based on selected unit
  observe({
    available_countries <- sort(unique(valid_by_unit()$area))
    current_selection <- input$countries
    
    # Keep still valid selections
    valid_selection <- intersect(current_selection, available_countries)
    
    # If no valid selection, use user specified 5 countries as default
    if (length(valid_selection) == 0) {
      # Prioritize user specified 5 countries: China, India, USA, France, UK
      user_countries <- c("China", "India", "United States of America", "France", "United Kingdom of Great Britain and Northern Ireland")
      common_valid <- intersect(user_countries, available_countries)
      
      if (length(common_valid) >= 5) {
        valid_selection <- head(common_valid, 5)
      } else {
        # If user specified countries insufficient, supplement with other countries
        other <- setdiff(available_countries, user_countries)
        valid_selection <- c(common_valid, head(other, 5 - length(common_valid)))
      }
    }
    
    updateSelectInput(session, "countries", 
                      choices = available_countries, 
                      selected = valid_selection)
  })
  
  # Dynamic update: Update available items based on selected unit
  observe({
    available_items <- sort(unique(valid_by_unit()$item))
    current_selection <- input$items
    
    # Keep still valid selections
    valid_selection <- intersect(current_selection, available_items)
    
    # If no valid selection, use common items as default (based on current unit type)
    if (length(valid_selection) == 0) {
      # Select appropriate default items based on current unit type
      current_unit <- input$unit_type
      common_items_for_unit <- if (current_unit %in% names(common_items_by_unit)) {
        common_items_by_unit[[current_unit]]
      } else if (grepl("An|Head", current_unit, ignore.case = TRUE)) {
        # If unit contains "An" or "Head", likely livestock data
        c("Cattle", "Chickens", "Pigs", "Sheep")
      } else {
        # Default to user specified 5 crops: Maize, Sugar cane, Wheat, Rice, Potatoes
        c("Maize (corn)", "Sugar cane", "Wheat", "Rice", "Potatoes")
      }
      common_valid <- intersect(common_items_for_unit, available_items)
      
      # For production units, default to 5 items (user specified 5 crops)
      target_count <- if (current_unit %in% c("t", "tonnes")) 5 else 4
      
      if (length(common_valid) >= target_count) {
        valid_selection <- head(common_valid, target_count)
      } else {
        # If insufficient, supplement with other options
        additional <- setdiff(available_items, common_valid)
        valid_selection <- c(common_valid, head(additional, target_count - length(common_valid)))
      }
    }
    
    updateSelectInput(session, "items", 
                      choices = available_items, 
                      selected = valid_selection)
  })
  
  # Reactive data filtering
  filtered_data <- reactive({
    req(input$countries, input$items, input$unit_type)
    
    df |>
      filter(year >= input$year_range[1] & year <= input$year_range[2]) |>
      filter(area %in% input$countries) |>
      filter(item %in% input$items) |>
      filter(unit == input$unit_type)
  })
  
  # Overview chart 1: Time trend
  output$overview_plot1 <- renderPlotly({
    data <- filtered_data() |>
      group_by(year) |>
      summarise(total_value = sum(value, na.rm = TRUE), .groups = "drop")
    
    validate(
      need(nrow(data) > 0, "No data available, please adjust filter conditions")
    )
    
    p <- ggplot(data, aes(x = year, y = total_value)) +
      geom_line(color = "steelblue", linewidth = 1) +
      geom_point(color = "steelblue", size = 2) +
      labs(title = "Global Production Trend",
           x = "Year", y = paste0("Total Production (", input$unit_type, ")")) +
      custom_theme() +
      theme(axis.text.x = element_text(angle = 45, hjust = 1, size = 10)) +
      scale_x_continuous(breaks = scales::pretty_breaks(n = 10))
    
    if (input$log_scale) {
      p <- p + scale_y_log10(labels = scales::comma)
    } else {
      p <- p + scale_y_continuous(labels = scales::comma)
    }
    
    ggplotly(p) |>
      layout(xaxis = list(tickangle = -45))
  })
  
  # Overview chart 2: Top items
  output$overview_plot2 <- renderPlotly({
    data <- filtered_data() |>
      group_by(item) |>
      summarise(total_value = sum(value, na.rm = TRUE), .groups = "drop") |>
      arrange(desc(total_value)) |>
      slice_head(n = 10)
    
    validate(
      need(nrow(data) > 0, "No data available, please adjust filter conditions")
    )
    
    p <- ggplot(data, aes(x = total_value, y = reorder(item, total_value))) +
      geom_col(fill = "lightcoral") +
      labs(title = "Top 10 Items",
           x = paste0("Total Production (", input$unit_type, ")"), y = "Item") +
      custom_theme() +
      scale_x_continuous(labels = scales::comma)
    
    ggplotly(p)
  })
  
  # Overview table
  output$overview_table <- DT::renderDataTable({
    data <- filtered_data() |>
      group_by(area, item) |>
      summarise(total_value = sum(value, na.rm = TRUE), .groups = "drop") |>
      arrange(desc(total_value))
    
    validate(
      need(nrow(data) > 0, "No data available, please adjust filter conditions")
    )
    
    DT::datatable(data,
                  options = list(pageLength = 10, scrollX = TRUE),
                  caption = "Data Summary by Country and Item",
                  colnames = c("Country/Region", "Item", paste0("Total Production (", input$unit_type, ")"))) |>
      DT::formatRound(columns = "total_value", digits = 0)
  })
  
  # Trend analysis chart
  output$trend_plot <- renderPlotly({
    data <- filtered_data() |>
      group_by(area, year) |>
      summarise(total_value = sum(value, na.rm = TRUE), .groups = "drop")
    
    validate(
      need(nrow(data) > 0, "No data available, please adjust filter conditions")
    )
    
    p <- ggplot(data, aes(x = year, y = total_value, color = area)) +
      geom_line(linewidth = 1) +
      geom_point(size = 1.5) +
      labs(title = "Production Trend Comparison by Country",
           x = "Year", y = paste0("Production (", input$unit_type, ")"), color = "Country/Region") +
      custom_theme() +
      theme(axis.text.x = element_text(angle = 45, hjust = 1, size = 10)) +
      scale_x_continuous(breaks = scales::pretty_breaks(n = 10))
    
    if (input$show_trend) {
      p <- p + geom_smooth(method = "lm", se = FALSE, linetype = "dashed", linewidth = 0.5)
    }
    
    if (input$log_scale) {
      p <- p + scale_y_log10(labels = scales::comma)
    } else {
      p <- p + scale_y_continuous(labels = scales::comma)
    }
    
    ggplotly(p) |>
      layout(xaxis = list(tickangle = -45))
  })
  
  # Trend analysis table
  output$trend_table <- DT::renderDataTable({
    data_wide <- filtered_data() |>
      group_by(area, item, year) |>
      summarise(value = sum(value, na.rm = TRUE), .groups = "drop") |>
      arrange(area, item, year)
    
    validate(
      need(nrow(data_wide) > 0, "No data available, please adjust filter conditions")
    )
    
    data <- data_wide |>
      group_by(area, item) |>
      summarise(
        start_year = min(year),
        end_year = max(year),
        start_value = first(value[year == start_year]),
        end_value = first(value[year == end_year]),
        change = end_value - start_value,
        growth_rate = if_else(start_value > 0, (end_value / start_value - 1) * 100, NA_real_),
        .groups = "drop"
      ) |>
      arrange(desc(abs(growth_rate)))
    
    DT::datatable(data,
                  options = list(pageLength = 10, scrollX = TRUE),
                  caption = "Growth Rate Analysis",
                  colnames = c("Country/Region", "Item", "Start Year", "End Year", 
                               "Start Value", "End Value", "Change", "Growth Rate (%)")) |>
      DT::formatRound(columns = c("start_value", "end_value", "change"), digits = 0) |>
      DT::formatRound(columns = "growth_rate", digits = 2)
  })
  
  # Structure analysis chart 1: Country contribution
  output$structure_plot1 <- renderPlotly({
    data <- filtered_data() |>
      group_by(area) |>
      summarise(total_value = sum(value, na.rm = TRUE), .groups = "drop") |>
      filter(total_value > 0) |>
      arrange(desc(total_value)) |>
      slice_head(n = 10) |>
      mutate(
        # Simplify country names to avoid x-axis overlap
        area_short = case_when(
          area == "United States of America" ~ "USA",
          area == "United Kingdom of Great Britain and Northern Ireland" ~ "UK",
          area == "Russian Federation" ~ "Russia",
          area == "Democratic Republic of the Congo" ~ "DR Congo",
          area == "Iran (Islamic Republic of)" ~ "Iran",
          area == "Republic of Korea" ~ "South Korea",
          area == "Democratic People's Republic of Korea" ~ "North Korea",
          area == "Venezuela (Bolivarian Republic of)" ~ "Venezuela",
          area == "Syrian Arab Republic" ~ "Syria",
          area == "United Republic of Tanzania" ~ "Tanzania",
          TRUE ~ area
        )
      )
    
    validate(
      need(nrow(data) > 0, "No data available, please adjust filter conditions")
    )
    
    p <- ggplot(data, aes(x = total_value, y = reorder(area_short, total_value))) +
      geom_col(fill = "#27ae60", alpha = 0.8) +
      labs(
        title = "Top 10 Country Contributions",
        x = paste0("Total Production (", input$unit_type, ")"), 
        y = ""
      ) +
      scale_x_continuous(labels = comma) +
      custom_theme() +
      theme(
        axis.text.y = element_text(size = 10)  # Ensure y-axis labels are clear
      )
    
    ggplotly(p)
  })
  
  # Structure analysis chart 2: Item distribution
  output$structure_plot2 <- renderPlotly({
    data <- filtered_data() |>
      group_by(item) |>
      summarise(total_value = sum(value, na.rm = TRUE), .groups = "drop") |>
      filter(total_value > 0) |>
      arrange(desc(total_value)) |>
      slice_head(n = 10) |>
      mutate(
        item_short = str_trunc(item, 15),  # Shorten item names
        percentage = round(total_value / sum(total_value) * 100, 1)
      )
    
    validate(
      need(nrow(data) > 0, "No data available, please adjust filter conditions")
    )
    
    # Fix: Use plot_ly directly to create pie chart, avoid ggplotly conversion issues
    plot_ly(
      data,
      labels = ~item_short,
      values = ~total_value,
      type = "pie",
      textposition = "inside",
      textinfo = "label+percent",
      hoverinfo = "text",
      text = ~paste(item_short, "<br>", format(total_value, big.mark = ","), "<br>", percentage, "%"),
      marker = list(
        colors = RColorBrewer::brewer.pal(min(10, nrow(data)), "Set3"),
        line = list(color = "white", width = 2)
      )
    ) |>
      layout(
        title = list(text = "Item Distribution Pie Chart", font = list(size = 14)),
        showlegend = TRUE,
        legend = list(orientation = "v", x = 1.05, y = 0.5),
        margin = list(l = 50, r = 50, t = 50, b = 50)
      )
  })
  
  # Structure analysis table
  output$structure_table <- DT::renderDataTable({
    data <- filtered_data() |>
      group_by(area, item) |>
      summarise(total_value = sum(value, na.rm = TRUE), .groups = "drop") |>
      filter(total_value > 0) |>
      pivot_wider(names_from = item, values_from = total_value, values_fill = 0)
    
    validate(
      need(nrow(data) > 0, "No data available, please adjust filter conditions")
    )
    
    # Sort by row sum (descending) - Fixed: use across instead of select(data, ...)
    data <- data |>
      mutate(Total = rowSums(across(where(is.numeric)), na.rm = TRUE)) |>
      arrange(desc(Total))
    
    DT::datatable(data,
                  options = list(pageLength = 10, scrollX = TRUE),
                  caption = "Country-Item Cross Table") |>
      DT::formatRound(columns = 2:ncol(data), digits = 0)
  })
  
  # Data quality chart
  output$quality_plot <- renderPlotly({
    data <- df |>
      filter(year >= input$year_range[1] & year <= input$year_range[2]) |>
      filter(unit == input$unit_type) |>
      group_by(year) |>
      summarise(
        total_obs = n(),
        missing_obs = sum(is.na(value)),
        completeness = round((total_obs - missing_obs) / total_obs * 100, 2),
        missing_rate = round(missing_obs / total_obs * 100, 2),
        .groups = "drop"
      )
    
    validate(
      need(nrow(data) > 0, "No data available, please adjust filter conditions")
    )
    
    p <- ggplot(data, aes(x = year)) +
      geom_line(aes(y = completeness, color = "Completeness"), linewidth = 1) +
      geom_point(aes(y = completeness, color = "Completeness"), size = 2) +
      geom_line(aes(y = missing_rate, color = "Missing Rate"), linewidth = 1) +
      geom_point(aes(y = missing_rate, color = "Missing Rate"), size = 2) +
      labs(title = "Data Completeness and Missing Rate Trend",
           x = "Year", y = "Percentage (%)",
           color = "Indicator") +
      scale_color_manual(values = c("Completeness" = "steelblue", "Missing Rate" = "red")) +
      custom_theme() +
      theme(axis.text.x = element_text(angle = 45, hjust = 1, size = 10)) +
      scale_x_continuous(breaks = scales::pretty_breaks(n = 10))
    
    ggplotly(p) |>
      layout(xaxis = list(tickangle = -45))
  })
  
  # Data quality table
  output$quality_table <- DT::renderDataTable({
    data <- df |>
      filter(year >= input$year_range[1] & year <= input$year_range[2]) |>
      filter(unit == input$unit_type) |>
      filter(area %in% input$countries) |>
      group_by(area) |>
      summarise(
        total_obs = n(),
        missing_obs = sum(is.na(value)),
        completeness = round((total_obs - missing_obs) / total_obs * 100, 2),
        missing_rate = round(missing_obs / total_obs * 100, 2),
        avg_value = round(mean(value, na.rm = TRUE), 2),
        .groups = "drop"
      ) |>
      arrange(desc(completeness))
    
    validate(
      need(nrow(data) > 0, "No data available, please adjust filter conditions")
    )
    
    DT::datatable(data,
                  options = list(pageLength = 10, scrollX = TRUE),
                  caption = "Data Quality Statistics by Country (Sorted by Completeness)",
                  colnames = c("Country/Region", "Total Observations", "Missing Count", 
                               "Completeness (%)", "Missing Rate (%)", "Average Value"))
  })
  
  # ==========================================
  # Dataset Overview Page (New)
  # ==========================================
  
  # Basic info - Time span
  output$dataset_time_span <- renderText({
    glue("{year_range[1]} - {year_range[2]} ({year_range[2] - year_range[1] + 1} years)")
  })
  
  # Basic info - Geographic coverage
  output$dataset_geo_coverage <- renderText({
    glue("{length(country_list)} countries/regions")
  })
  
  # Basic info - Total observations
  output$dataset_total_obs <- renderText({
    format(total_obs, big.mark = ",")
  })
  
  # Basic info - Valid data
  output$dataset_valid_obs <- renderText({
    glue("{format(total_obs - missing_obs, big.mark = ',')} ({100 - missing_rate}%)")
  })
  
  # Item composition by unit (stacked bar chart)
  output$unit_composition_plot <- renderPlotly({
    data <- df |>
      group_by(unit, item) |>
      summarise(count = n(), .groups = "drop") |>
      group_by(unit) |>
      mutate(
        total_items = n_distinct(item),
        percentage = count / sum(count) * 100
      ) |>
      arrange(unit, desc(count)) |>
      group_by(unit) |>
      slice_head(n = 10) |>  # Show top 10 items per unit
      ungroup()
    
    p <- ggplot(data, aes(x = reorder(unit, total_items), y = count, fill = item)) +
      geom_col(position = "stack") +
      coord_flip() +
      labs(
        title = "Item Distribution by Unit Type",
        subtitle = "Top 10 items shown per unit",
        x = "Unit Type",
        y = "Number of Observations",
        fill = "Item"
      ) +
      scale_y_continuous(labels = comma) +
      custom_theme() +
      theme(legend.position = "none")  # Too many items, hide legend
    
    ggplotly(p)
  })
  
  # Production statistics by unit
  output$unit_stats_table <- DT::renderDataTable({
    data <- df |>
      group_by(unit) |>
      summarise(
        Items = n_distinct(item),
        Countries = n_distinct(area),
        Observations = n(),
        `Valid Data` = sum(!is.na(value)),
        Completeness = round(`Valid Data` / Observations * 100, 1),
        Average = round(mean(value, na.rm = TRUE), 2),
        Median = round(median(value, na.rm = TRUE), 2),
        Maximum = round(max(value, na.rm = TRUE), 2),
        .groups = "drop"
      ) |>
      arrange(desc(Observations))
    
    DT::datatable(
      data,
      options = list(pageLength = 10, scrollX = TRUE),
      rownames = FALSE,
      caption = "Statistical Summary by Unit Type"
    ) |>
      formatRound(c('Average', 'Median', 'Maximum'), digits = 2) |>
      formatStyle('Completeness',
                  background = styleColorBar(c(0, 100), '#66bb6a'),
                  backgroundSize = '90% 80%',
                  backgroundRepeat = 'no-repeat',
                  backgroundPosition = 'center')
  })
  
  # Main crops/livestock products list (by unit)
  output$items_by_unit_table <- DT::renderDataTable({
    # Get top 20 items per unit
    data <- df |>
      group_by(unit, item) |>
      summarise(
        `Total Production` = sum(value, na.rm = TRUE),
        Observations = n(),
        Countries = n_distinct(area),
        .groups = "drop"
      ) |>
      group_by(unit) |>
      arrange(desc(`Total Production`)) |>
      slice_head(n = 20) |>
      mutate(Rank = row_number()) |>
      ungroup() |>
      select(Unit = unit, Rank, Item = item, `Total Production`, Observations, Countries) |>
      arrange(Unit, Rank)
    
    DT::datatable(
      data,
      options = list(pageLength = 15, scrollX = TRUE),
      filter = "top",
      rownames = FALSE,
      caption = "Main Items by Unit Type (sorted by total production, top 20 per unit)"
    ) |>
      formatRound('Total Production', digits = 0) |>
      formatStyle('Rank',
                  background = styleColorBar(c(1, 20), '#e8f5e9'),
                  backgroundSize = '90% 80%',
                  backgroundRepeat = 'no-repeat',
                  backgroundPosition = 'center')
  })
  
  # Regional coverage (by continent)
  output$region_coverage_plot <- renderPlotly({
    # Simplified: determine region by country name
    data <- df |>
      distinct(area) |>
      mutate(
        region = case_when(
          str_detect(area, "China|India|Japan|Korea|Indonesia|Thailand|Vietnam|Malaysia|Philippines|Pakistan|Bangladesh") ~ "Asia",
          str_detect(area, "United States|Canada|Mexico|Brazil|Argentina|Chile|Colombia|Peru") ~ "Americas",
          str_detect(area, "United Kingdom|Germany|France|Italy|Spain|Netherlands|Belgium|Poland|Ukraine|Russia") ~ "Europe",
          str_detect(area, "Nigeria|Egypt|South Africa|Kenya|Ethiopia|Ghana|Tanzania") ~ "Africa",
          str_detect(area, "Australia|New Zealand") ~ "Oceania",
          TRUE ~ "Others"
        )
      ) |>
      count(region, name = "count") |>
      arrange(desc(count))
    
    plot_ly(
      data,
      labels = ~region,
      values = ~count,
      type = "pie",
      textposition = "inside",
      textinfo = "label+percent+value",
      hoverinfo = "text",
      text = ~paste(region, "<br>", count, "countries"),
      marker = list(
        colors = c("#66bb6a", "#81c784", "#a5d6a7", "#c8e6c9", "#e8f5e9", "#f1f8e9"),
        line = list(color = "white", width = 2)
      )
    ) |>
      layout(
        title = list(text = "Regional Distribution of Data Coverage", font = list(size = 14)),
        showlegend = TRUE,
        legend = list(orientation = "v", x = 1.05, y = 0.5)
      )
  })
  
  # Data volume distribution (by year)
  output$data_volume_plot <- renderPlotly({
    data <- df |>
      group_by(year) |>
      summarise(
        `Total Observations` = n(),
        `Valid Data` = sum(!is.na(value)),
        `Missing Data` = sum(is.na(value)),
        .groups = "drop"
      )
    
    p <- ggplot(data, aes(x = year)) +
      geom_area(aes(y = `Valid Data`, fill = "Valid Data"), alpha = 0.7) +
      geom_area(aes(y = `Missing Data`, fill = "Missing Data"), alpha = 0.5) +
      labs(
        title = "Data Volume Over Time",
        subtitle = "Blue: Valid Data, Red: Missing Data",
        x = "Year",
        y = "Number of Observations",
        fill = "Data Type"
      ) +
      scale_y_continuous(labels = comma) +
      scale_fill_manual(values = c("Valid Data" = "#66bb6a", "Missing Data" = "#e74c3c")) +
      custom_theme() +
      theme(axis.text.x = element_text(angle = 45, hjust = 1, size = 9))
    
    ggplotly(p)
  })
  
  # ==========================================
  # Data browser table
  # ==========================================
  
  output$data_table <- DT::renderDataTable({
    data <- filtered_data() |>
      select(area, item, year, value) |>
      arrange(desc(value))
    
    validate(
      need(nrow(data) > 0, "No data available, please adjust filter conditions")
    )
    
    DT::datatable(data,
                  options = list(pageLength = 20, scrollX = TRUE),
                  caption = "Detailed Data Table",
                  colnames = c("Country/Region", "Item", "Year", paste0("Value (", input$unit_type, ")"))) |>
      DT::formatRound(columns = "value", digits = 2)
  })
  
  # Download chart
  output$download_plot <- downloadHandler(
    filename = function() {
      paste("fao_analysis_", Sys.Date(), ".png", sep = "")
    },
    content = function(file) {
      # Save the current overview plot
      data <- filtered_data() |>
        group_by(year) |>
        summarise(total_value = sum(value, na.rm = TRUE), .groups = "drop")
      
      p <- ggplot(data, aes(x = year, y = total_value)) +
        geom_line(color = "steelblue", linewidth = 1) +
        geom_point(color = "steelblue", size = 2) +
        labs(title = "Global Production Trend",
             x = "Year", y = paste0("Total Production (", input$unit_type, ")")) +
        custom_theme()
      
      ggsave(file, plot = p, width = 10, height = 6, dpi = 300)
    }
  )
  
  # Download data
  output$download_data <- downloadHandler(
    filename = function() {
      paste("fao_data_", Sys.Date(), ".csv", sep = "")
    },
    content = function(file) {
      write_csv(filtered_data(), file)
    }
  )
}

# ============================================================================
# 7. Run Application
# ============================================================================

shinyApp(ui = ui, server = server)

