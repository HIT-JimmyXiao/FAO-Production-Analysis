# FAO Crops & Livestock Production Interactive Dashboard
# FAO 农作物与畜牧业产量交互式仪表板
# Version: 2.0
# Last Updated: 2025

# ============================================================================
# 1. 加载必要的包
# ============================================================================
library(shiny)
library(tidyverse)
library(janitor)
library(scales)
library(glue)
library(plotly)
library(DT)

# ============================================================================
# 2. 数据加载与处理函数
# ============================================================================

# 安全读取CSV函数
read_csv_safely <- function(path) {
  readr::read_csv(path, show_col_types = FALSE, progress = FALSE, guess_max = 200000) |>
    janitor::clean_names()
}

# 转换长表函数
pivot_fao_years <- function(df) {
  year_cols <- names(df)[str_detect(names(df), "^y\\d{4}$")]
  if (length(year_cols) == 0) {
    stop("未发现年份列（形如 y1961..y2023）")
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
# 3. 数据加载
# ============================================================================

cat("正在加载FAO数据...\n")

# 数据文件路径
path_noflag <- "Production_Crops_Livestock_E_All_Data_NOFLAG.csv"
path_area <- "Production_Crops_Livestock_E_AreaCodes.csv"
path_elem <- "Production_Crops_Livestock_E_Elements.csv"
path_item <- "Production_Crops_Livestock_E_ItemCodes.csv"

# 检查文件是否存在
if (!file.exists(path_noflag)) {
  stop("数据文件不存在: ", path_noflag)
}

# 读取数据
raw <- read_csv_safely(path_noflag)
cat("原始数据列名:", paste(names(raw)[1:5], collapse = ", "), "...\n")
cat("注意：主数据文件已包含完整的area、item、element、unit信息\n")

# 转换长表
noflag_long <- pivot_fao_years(raw) |>
  mutate(
    area_code = as.character(area_code),
    item_code = as.character(item_code),
    element_code = as.character(element_code)
  )

# 主数据集 - 直接使用，无需额外映射
df <- noflag_long |>
  relocate(area, item, element, unit, .after = area_code)

# 定义关键元素
prod_keys <- c("production", "production quantity", "生产")
area_keys <- c("area harvested", "harvested area", "面积")
yield_keys <- c("yield", "tonnes per hectare", "单产")

# 基本统计
year_range <- range(df$year, na.rm = TRUE)

# 获取所有唯一的单位（用于指标选择）
unit_list <- sort(unique(df$unit))

# 创建有效的国家-项目-单位组合映射表（只包含实际存在数据的组合）
valid_combinations <- df |>
  filter(!is.na(value)) |>
  select(area, item, unit) |>
  distinct()

# 初始列表（用于首次加载）
country_list <- sort(unique(valid_combinations$area))
item_list <- sort(unique(valid_combinations$item))

# 定义常见的国家和项目（用于默认选择 - 基于用户截图设置）
# 用户指定的默认国家：China, India, USA, France, UK
common_countries <- c("China", "India", "United States of America", "France", "United Kingdom of Great Britain and Northern Ireland")

# 定义不同单位类型下的常见项目
# 注意：必须根据实际单位来选择对应的项目类型
common_items_by_unit <- list(
  # 产量单位（t = tonnes 吨）：用户指定的默认作物
  # Maize, Sugar cane, Wheat, Rice, Potatoes
  "t" = c("Maize (corn)", "Sugar cane", "Wheat", "Rice", "Potatoes"),
  # 动物数量单位：畜牧业
  "1000 An" = c("Cattle", "Chickens", "Pigs", "Sheep"),
  "An" = c("Cattle", "Chickens", "Pigs", "Sheep"),
  "1000 Head" = c("Cattle", "Pigs", "Sheep", "Goats"),
  # 面积单位：主要作物
  "ha" = c("Wheat", "Maize (corn)", "Rice", "Soya beans"),
  # 单产单位：主要作物
  "kg/ha" = c("Wheat", "Maize (corn)", "Rice", "Soya beans"),
  "hg/ha" = c("Wheat", "Maize (corn)", "Rice", "Soya beans")
)

# 默认单位：优先选择产量单位（tonnes/t）来体现报告核心数据
preferred_units <- c("t", "tonnes")
default_unit <- if (any(preferred_units %in% unit_list)) {
  preferred_units[which(preferred_units %in% unit_list)[1]]
} else {
  unit_list[1]
}

# 默认使用产量数据对应的项目（用户指定的5大作物）
first_unit <- default_unit
common_items <- if (first_unit %in% names(common_items_by_unit)) {
  common_items_by_unit[[first_unit]]
} else {
  # 如果单位不在预定义列表中，使用用户指定的5大作物
  c("Maize (corn)", "Sugar cane", "Wheat", "Rice", "Potatoes")
}

# 确保默认选择在有效列表中
default_countries <- intersect(common_countries, country_list)
default_items <- intersect(common_items, item_list)

# 如果默认选择不足5个（用户指定的5个国家/作物），补充其他选项
if (length(default_countries) < 5) {
  additional_countries <- setdiff(country_list, default_countries)
  default_countries <- c(default_countries, head(additional_countries, 5 - length(default_countries)))
}

if (length(default_items) < 5) {
  additional_items <- setdiff(item_list, default_items)
  default_items <- c(default_items, head(additional_items, 5 - length(default_items)))
}

# 数据统计信息
cat("数据加载完成！\n")
cat(glue("年份范围: {year_range[1]} - {year_range[2]}\n"))
cat(glue("国家/地区: {length(country_list)}\n"))
cat(glue("项目: {length(item_list)}\n"))
cat(glue("单位类型: {length(unit_list)}\n"))
cat(glue("有效组合数: {format(nrow(valid_combinations), big.mark = ',')}\n"))
cat("\n=== 默认选择（基于FAO分析报告） ===\n")
cat(glue("默认国家: {paste(default_countries, collapse = ', ')}\n"))
cat(glue("默认作物: {paste(default_items, collapse = ', ')}\n"))

# 缺失值统计
total_obs <- nrow(df)
missing_obs <- sum(is.na(df$value))
missing_rate <- round(missing_obs / total_obs * 100, 2)
cat(glue("总观测数: {format(total_obs, big.mark = ',')}\n"))
cat(glue("缺失值: {format(missing_obs, big.mark = ',')} ({missing_rate}%)\n"))
cat(glue("有效数据: {format(total_obs - missing_obs, big.mark = ',')} ({100 - missing_rate}%)\n"))

# ============================================================================
# 4. 自定义主题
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
# 5. UI定义
# ============================================================================

ui <- fluidPage(
  # 应用标题
  titlePanel(
    div(
      style = "background: linear-gradient(135deg, #2ecc71 0%, #27ae60 100%); 
               padding: 20px; 
               border-radius: 10px; 
               box-shadow: 0 4px 6px rgba(0,0,0,0.1);
               margin-bottom: 20px;",
      h2("🌾 FAO 农作物与畜牧业产量分析仪表板", 
         style = "color: white; 
                  margin: 0; 
                  text-shadow: 2px 2px 4px rgba(0,0,0,0.2);
                  font-weight: bold;"),
      p("全球农业生产数据交互式可视化平台 | 芒种节气·农业丰收", 
        style = "color: #e8f5e9; 
                 font-size: 14px; 
                 margin: 5px 0 0 0;")
    )
  ),
  
  # 主题样式 - 绿色农业主题
  tags$head(
    tags$style(HTML("
      /* 全局背景 - 淡绿色渐变 */
      body {
        background: linear-gradient(to bottom, #f1f8e9 0%, #e8f5e9 100%);
        font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
      }
      
      /* 主容器 */
      .container-fluid {
        background-color: rgba(255, 255, 255, 0.95);
        border-radius: 10px;
        padding: 20px;
        box-shadow: 0 4px 6px rgba(0,0,0,0.1);
      }
      
      /* 侧边栏样式 */
      .well {
        background: linear-gradient(135deg, #ffffff 0%, #f1f8e9 100%);
        border: 2px solid #81c784;
        border-radius: 10px;
        box-shadow: 0 2px 4px rgba(0,0,0,0.1);
      }
      
      /* 标题样式 */
      h3, h4 {
        color: #2e7d32;
        font-weight: bold;
        border-bottom: 2px solid #81c784;
        padding-bottom: 8px;
        margin-top: 20px;
      }
      
      /* 标签页样式 */
      .nav-pills > li > a {
        background-color: #e8f5e9;
        color: #2e7d32;
        border-radius: 20px;
        margin: 2px;
        transition: all 0.3s;
      }
      
      .nav-pills > li.active > a,
      .nav-pills > li.active > a:hover,
      .nav-pills > li.active > a:focus {
        background: linear-gradient(135deg, #66bb6a 0%, #43a047 100%);
        color: white;
        box-shadow: 0 2px 4px rgba(0,0,0,0.2);
      }
      
      .nav-pills > li > a:hover {
        background-color: #c8e6c9;
        color: #1b5e20;
      }
      
      /* 按钮样式 */
      .btn-primary {
        background: linear-gradient(135deg, #66bb6a 0%, #43a047 100%);
        border: none;
        border-radius: 20px;
        padding: 10px 20px;
        transition: all 0.3s;
        box-shadow: 0 2px 4px rgba(0,0,0,0.2);
      }
      
      .btn-primary:hover {
        background: linear-gradient(135deg, #43a047 0%, #2e7d32 100%);
        transform: translateY(-2px);
        box-shadow: 0 4px 8px rgba(0,0,0,0.3);
      }
      
      /* 输入框样式 */
      .form-control,
      .selectize-input {
        border: 2px solid #a5d6a7;
        border-radius: 8px;
        transition: all 0.3s;
      }
      
      .form-control:focus,
      .selectize-input.focus {
        border-color: #66bb6a;
        box-shadow: 0 0 0 0.2rem rgba(102, 187, 106, 0.25);
      }
      
      /* 滑块样式 */
      .irs-bar {
        background: linear-gradient(to bottom, #66bb6a, #43a047);
      }
      
      .irs-from, .irs-to, .irs-single {
        background: #43a047;
      }
      
      /* 错误信息样式 */
      .shiny-output-error {
        color: #c62828;
        background-color: #ffebee;
        padding: 10px;
        border-radius: 5px;
        border-left: 4px solid #e53935;
      }
      
      .shiny-output-error:before {
        content: '⚠️ 错误: ';
        font-weight: bold;
      }
      
      /* 数据表格样式 */
      .dataTables_wrapper {
        border-radius: 8px;
        overflow: hidden;
      }
      
      table.dataTable thead {
        background: linear-gradient(135deg, #66bb6a 0%, #43a047 100%);
        color: white;
      }
      
      table.dataTable tbody tr:hover {
        background-color: #e8f5e9;
      }
      
      /* 信息框样式 */
      .info-box {
        background: linear-gradient(135deg, #e8f5e9 0%, #c8e6c9 100%);
        padding: 15px;
        border-radius: 10px;
        border-left: 5px solid #43a047;
        margin: 10px 0;
        box-shadow: 0 2px 4px rgba(0,0,0,0.1);
      }
      
      /* HR分隔线样式 */
      hr {
        border-top: 2px solid #a5d6a7;
        margin: 20px 0;
      }
      
      /* 图表容器样式 */
      .plotly,
      .shiny-plot-output {
        border-radius: 10px;
        box-shadow: 0 2px 4px rgba(0,0,0,0.1);
        background-color: white;
        padding: 10px;
      }
    "))
  ),
  
  # 侧边栏布局
  sidebarLayout(
    # 侧边栏面板
    sidebarPanel(
      width = 3,
      
      div(
        style = "background: linear-gradient(135deg, #66bb6a 0%, #43a047 100%); 
                 padding: 12px; 
                 border-radius: 8px; 
                 margin-bottom: 15px;
                 box-shadow: 0 2px 4px rgba(0,0,0,0.1);",
        h4("🌱 数据筛选", 
           style = "color: white; 
                    margin: 0; 
                    text-shadow: 1px 1px 2px rgba(0,0,0,0.2);")
      ),
      
      # 年份选择
      sliderInput(
        "year_range", 
        "年份范围", 
        min = year_range[1], 
        max = year_range[2],
        value = c(max(year_range[1], year_range[2] - 10), year_range[2]),
        step = 1,
        sep = ""
      ),
      
      # 单位选择（首先选择单位，决定数据类型）
      # 默认选择产量单位以体现报告核心数据
      selectInput(
        "unit_type", 
        "选择单位（指标类型）",
        choices = unit_list,
        selected = default_unit
      ),
      
      # 国家选择（动态更新）
      # 默认选择用户指定的5个国家
      selectInput(
        "countries", 
        "选择国家/地区",
        choices = country_list,
        selected = head(default_countries, 5),
        multiple = TRUE
      ),
      
      # 项目选择（动态更新）
      # 默认选择用户指定的5大作物
      selectInput(
        "items", 
        "选择项目",
        choices = item_list,
        selected = head(default_items, 5),
        multiple = TRUE
      ),
      
      div(
        style = "background: linear-gradient(135deg, #66bb6a 0%, #43a047 100%); 
                 padding: 12px; 
                 border-radius: 8px; 
                 margin: 15px 0;
                 box-shadow: 0 2px 4px rgba(0,0,0,0.1);",
        h4("⚙️ 显示选项", 
           style = "color: white; 
                    margin: 0; 
                    text-shadow: 1px 1px 2px rgba(0,0,0,0.2);")
      ),
      
      # 显示选项
      checkboxInput("show_trend", "显示趋势线", value = TRUE),
      checkboxInput("log_scale", "对数刻度", value = FALSE),
      
      br(),
      
      # 下载按钮
      downloadButton("download_data", "📥 下载数据", class = "btn-primary btn-block"),
      br(),
      div(
        style = "background: #e8f5e9; 
                 padding: 10px; 
                 border-radius: 8px; 
                 border-left: 4px solid #43a047;
                 margin-top: 15px;",
        p(icon("info-circle"), " 数据来源: FAO", 
          style = "color: #2e7d32; 
                   font-size: 12px; 
                   margin: 0;
                   font-weight: bold;")
      )
    ),
    
    # 主面板
    mainPanel(
      width = 9,
      
      tabsetPanel(
        id = "main_tabs",
        type = "pills",
        
        # ========================================
        # 总览页面
        # ========================================
        tabPanel(
          "🌾 总览",
          icon = NULL,
          br(),
          fluidRow(
            column(6, plotlyOutput("overview_plot1", height = "350px")),
            column(6, plotlyOutput("overview_plot2", height = "350px"))
          ),
          br(),
          h4("数据明细"),
          DT::dataTableOutput("overview_table")
        ),
        
        # ========================================
        # 趋势分析页面
        # ========================================
        tabPanel(
          "📈 趋势分析",
          icon = NULL,
          br(),
          plotlyOutput("trend_plot", height = "400px"),
          br(),
          h4("增长率分析"),
          DT::dataTableOutput("trend_table")
        ),
        
        # ========================================
        # 结构分析页面
        # ========================================
        tabPanel(
          "🥧 结构分析",
          icon = NULL,
          br(),
          fluidRow(
            column(6, plotlyOutput("structure_plot1", height = "350px")),
            column(6, plotlyOutput("structure_plot2", height = "350px"))
          ),
          br(),
          h4("国家-项目交叉表"),
          DT::dataTableOutput("structure_table")
        ),
        
        # ========================================
        # 数据质量页面
        # ========================================
        tabPanel(
          "✅ 数据质量",
          icon = NULL,
          br(),
          plotlyOutput("quality_plot", height = "400px"),
          br(),
          h4("各国数据质量统计"),
          DT::dataTableOutput("quality_table")
        ),
        
        # ========================================
        # 数据集概览页面（新增）
        # ========================================
        tabPanel(
          "📋 数据集概览",
          icon = NULL,
          br(),
          fluidRow(
            column(12,
                   div(class = "info-box",
                       h4("📊 数据集基本信息"),
                       p(strong("数据来源："), "FAO 官方统计数据（FAOSTAT Production: Crops & Livestock）"),
                       p(strong("时间跨度："), textOutput("dataset_time_span", inline = TRUE)),
                       p(strong("地理覆盖："), textOutput("dataset_geo_coverage", inline = TRUE)),
                       p(strong("总观测数："), textOutput("dataset_total_obs", inline = TRUE)),
                       p(strong("有效数据："), textOutput("dataset_valid_obs", inline = TRUE))
                   )
            )
          ),
          br(),
          fluidRow(
            column(12, 
                   h4("📦 按单位分类的项目组成"),
                   plotlyOutput("unit_composition_plot", height = "400px")
            )
          ),
          br(),
          fluidRow(
            column(12,
                   h4("📈 按单位分类的产量统计"),
                   DT::dataTableOutput("unit_stats_table")
            )
          ),
          br(),
          fluidRow(
            column(12,
                   h4("🌾 主要作物/畜牧产品列表（按单位分类）"),
                   DT::dataTableOutput("items_by_unit_table")
            )
          ),
          br(),
          fluidRow(
            column(6,
                   h4("🌍 地区覆盖情况"),
                   plotlyOutput("region_coverage_plot", height = "350px")
            ),
            column(6,
                   h4("📊 数据量分布（按年份）"),
                   plotlyOutput("data_volume_plot", height = "350px")
            )
          )
        ),
        
        # ========================================
        # 数据浏览页面
        # ========================================
        tabPanel(
          "📊 数据浏览",
          icon = NULL,
          br(),
          h4("详细数据表"),
          DT::dataTableOutput("data_table")
        ),
        
        # ========================================
        # 关于页面
        # ========================================
        tabPanel(
          "ℹ️ 关于",
          icon = NULL,
          br(),
          div(
            style = "max-width: 800px; margin: auto;",
            h3("FAO 农作物与畜牧业产量分析仪表板", style = "color: #27ae60;"),
            p("本应用提供 FAO 农作物与畜牧业产量数据的交互式探索与可视化功能，帮助用户深入了解全球农业生产趋势。"),
            
            hr(),
            h4("功能特性"),
            tags$ul(
              tags$li(tags$b("总览："), "关键指标卡片和全球趋势概览"),
              tags$li(tags$b("趋势分析："), "时间序列对比和复合增长率(CAGR)分析"),
              tags$li(tags$b("结构分析："), "国家和项目分布及贡献度分析"),
              tags$li(tags$b("数据质量："), "完整度和缺失率统计分析"),
              tags$li(tags$b("数据浏览："), "可筛选、可排序的详细数据表")
            ),
            
            hr(),
            h4("数据来源"),
            p(tags$b("数据集："), "FAO官方统计数据（FAOSTAT Production: Crops & Livestock）"),
            tags$ul(
              tags$li(tags$b("时间跨度："), "1961-2023年（63年）"),
              tags$li(tags$b("地理覆盖："), "全球245个国家/地区"),
              tags$li(tags$b("产品种类："), "302种农作物和畜产品"),
              tags$li(tags$b("指标类型："), "8种指标（产量、面积、单产等）")
            ),
            
            hr(),
            h4("技术栈"),
            tags$ul(
              tags$li(tags$b("核心框架："), "R + Shiny"),
              tags$li(tags$b("数据处理："), "tidyverse (dplyr, tidyr)"),
              tags$li(tags$b("静态可视化："), "ggplot2"),
              tags$li(tags$b("交互可视化："), "plotly"),
              tags$li(tags$b("数据表格："), "DT (DataTables)")
            ),
            
            hr(),
            h4("使用建议"),
            tags$ol(
              tags$li("选择感兴趣的国家、项目和时间范围"),
              tags$li("在不同标签页之间切换查看多维度分析"),
              tags$li("使用\"显示趋势线\"和\"对数刻度\"优化可视化"),
              tags$li("点击\"下载数据\"按钮导出筛选后的数据"),
              tags$li("在\"数据质量\"页面检查数据完整性")
            ),
            
            hr(),
            div(
              style = "text-align: center; color: #95a5a6;",
              p("© 2025 FAO Crops & Livestock Analysis Project"),
              p("基于 FAO 公开数据构建 | 仅供研究与教育用途")
            )
          )
        )
      )
    )
  )
)

# ============================================================================
# 6. Server逻辑
# ============================================================================

server <- function(input, output, session) {
  
  # ==========================================
  # 动态更新国家和项目列表（基于选择的单位）
  # ==========================================
  
  # 根据单位筛选有效组合
  valid_by_unit <- reactive({
    req(input$unit_type)
    valid_combinations |>
      filter(unit == input$unit_type)
  })
  
  # 动态更新国家列表
  observe({
    available_countries <- sort(unique(valid_by_unit()$area))
    current_selection <- input$countries
    
    # 保留仍然有效的选择
    valid_selection <- intersect(current_selection, available_countries)
    
    # 如果没有有效选择，使用用户指定的5个国家作为默认
    if (length(valid_selection) == 0) {
      # 优先使用用户指定的5个国家：China, India, USA, France, UK
      user_countries <- c("China", "India", "United States of America", "France", "United Kingdom of Great Britain and Northern Ireland")
      common_valid <- intersect(user_countries, available_countries)
      
      if (length(common_valid) >= 5) {
        valid_selection <- head(common_valid, 5)
      } else {
        # 如果用户指定的国家不足5个，补充其他国家
        other <- setdiff(available_countries, user_countries)
        valid_selection <- c(common_valid, head(other, 5 - length(common_valid)))
      }
    }
    
    updateSelectInput(session, "countries",
                      choices = available_countries,
                      selected = valid_selection)
  })
  
  # 动态更新项目列表
  observe({
    available_items <- sort(unique(valid_by_unit()$item))
    current_selection <- input$items
    
    # 保留仍然有效的选择
    valid_selection <- intersect(current_selection, available_items)
    
    # 如果没有有效选择，使用常见项目作为默认（根据当前单位类型）
    if (length(valid_selection) == 0) {
      # 根据当前选择的单位类型选择合适的默认项目
      current_unit <- input$unit_type
      common_items_for_unit <- if (current_unit %in% names(common_items_by_unit)) {
        common_items_by_unit[[current_unit]]
      } else if (grepl("An|Head", current_unit, ignore.case = TRUE)) {
        # 如果单位包含"An"或"Head"，很可能是畜牧业数据
        c("Cattle", "Chickens", "Pigs", "Sheep")
      } else {
        # 默认使用用户指定的5大作物：Maize, Sugar cane, Wheat, Rice, Potatoes
        c("Maize (corn)", "Sugar cane", "Wheat", "Rice", "Potatoes")
      }
      common_valid <- intersect(common_items_for_unit, available_items)
      
      # 对于产量单位，默认选择5个（用户指定的5大作物）
      target_count <- if (current_unit %in% c("t", "tonnes")) 5 else 4
      
      if (length(common_valid) >= target_count) {
        valid_selection <- head(common_valid, target_count)
      } else {
        # 如果常见作物不足，补充其他选项
        additional <- setdiff(available_items, common_valid)
        valid_selection <- c(common_valid, head(additional, target_count - length(common_valid)))
      }
    }
    
    updateSelectInput(session, "items",
                      choices = available_items,
                      selected = valid_selection)
  })
  
  # ==========================================
  # 反应式数据筛选
  # ==========================================
  
  filtered_data <- reactive({
    req(input$countries, input$items, input$unit_type)
    
    df |>
      filter(year >= input$year_range[1] & year <= input$year_range[2]) |>
      filter(area %in% input$countries) |>
      filter(item %in% input$items) |>
      filter(unit == input$unit_type) |>
      filter(!is.na(value))  # 移除缺失值
  })
  
  # ==========================================
  # 总览图表1：时间趋势
  # ==========================================
  
  output$overview_plot1 <- renderPlotly({
    data <- filtered_data() |>
      group_by(year) |>
      summarise(total_value = sum(value, na.rm = TRUE), .groups = "drop") |>
      filter(total_value > 0)
    
    validate(
      need(nrow(data) > 0, "没有可用数据，请调整筛选条件")
    )
    
    p <- ggplot(data, aes(x = year, y = total_value)) +
      geom_line(color = "#3498db", linewidth = 1) +
      geom_point(color = "#3498db", size = 2) +
      labs(
        title = "时间趋势",
        subtitle = "选定条件下的总产量变化",
        x = "年份", 
        y = paste0("总产量 (", input$unit_type, ")")
      ) +
      custom_theme() +
      theme(
        axis.text.x = element_text(angle = 45, hjust = 1, size = 10)  # 旋转x轴标签
      ) +
      scale_x_continuous(breaks = scales::pretty_breaks(n = 10))  # 控制x轴刻度数量
    
    if (input$log_scale && min(data$total_value) > 0) {
      p <- p + scale_y_log10(labels = comma)
    } else {
      p <- p + scale_y_continuous(labels = comma)
    }
    
    ggplotly(p) |> 
      layout(
        hovermode = "x unified",
        xaxis = list(tickangle = -45)  # plotly中也设置角度
      )
  })
  
  # ==========================================
  # 总览图表2：Top项目
  # ==========================================
  
  output$overview_plot2 <- renderPlotly({
    data <- filtered_data() |>
      group_by(item) |>
      summarise(total_value = sum(value, na.rm = TRUE), .groups = "drop") |>
      filter(total_value > 0) |>
      arrange(desc(total_value)) |>
      slice_head(n = 10) |>
      mutate(item = str_trunc(item, 30))
    
    validate(
      need(nrow(data) > 0, "没有可用数据，请调整筛选条件")
    )
    
    p <- ggplot(data, aes(x = total_value, y = reorder(item, total_value))) +
      geom_col(fill = "#e74c3c", alpha = 0.8) +
      labs(
        title = "Top 10 项目",
        subtitle = "按总产量排序",
        x = paste0("总产量 (", input$unit_type, ")"), 
        y = ""
      ) +
      scale_x_continuous(labels = comma) +
      custom_theme()
    
    ggplotly(p)
  })
  
  # ==========================================
  # 总览表格
  # ==========================================
  
  output$overview_table <- DT::renderDataTable({
    data <- filtered_data() |>
      group_by(area, item) |>
      summarise(
        总产量 = sum(value, na.rm = TRUE),
        平均值 = mean(value, na.rm = TRUE),
        .groups = "drop"
      ) |>
      arrange(desc(总产量)) |>
      mutate(
        总产量 = round(总产量, 2),
        平均值 = round(平均值, 2)
      )
    
    DT::datatable(
      data,
      options = list(
        pageLength = 10,
        scrollX = TRUE,
        language = list(url = '//cdn.datatables.net/plug-ins/1.10.11/i18n/Chinese.json')
      ),
      rownames = FALSE
    ) |> formatRound(c('总产量', '平均值'), digits = 2)
  })
  
  # ==========================================
  # 趋势分析图表
  # ==========================================
  
  output$trend_plot <- renderPlotly({
    data <- filtered_data() |>
      group_by(area, year) |>
      summarise(total_value = sum(value, na.rm = TRUE), .groups = "drop") |>
      filter(total_value > 0)
    
    validate(
      need(nrow(data) > 0, "没有可用数据，请调整筛选条件")
    )
    
    p <- ggplot(data, aes(x = year, y = total_value, color = area)) +
      geom_line(linewidth = 1) +
      geom_point(size = 1.5) +
      labs(
        title = "各国产量趋势对比",
        x = "年份", 
        y = paste0("产量 (", input$unit_type, ")"), 
        color = "国家"
      ) +
      scale_y_continuous(labels = comma) +
      scale_x_continuous(breaks = scales::pretty_breaks(n = 10)) +
      custom_theme() +
      theme(
        legend.position = "right",
        axis.text.x = element_text(angle = 45, hjust = 1, size = 10)
      )
    
    if (input$show_trend && nrow(data) > 2) {
      p <- p + geom_smooth(method = "lm", se = FALSE, linetype = "dashed", linewidth = 0.5)
    }
    
    if (input$log_scale && min(data$total_value) > 0) {
      p <- p + scale_y_log10(labels = comma)
    }
    
    ggplotly(p) |> 
      layout(
        hovermode = "closest",
        xaxis = list(tickangle = -45)
      )
  })
  
  # ==========================================
  # 趋势分析表格
  # ==========================================
  
  output$trend_table <- DT::renderDataTable({
    data <- filtered_data() |>
      group_by(area, item) |>
      arrange(year) |>
      summarise(
        起始年份 = first(year),
        起始值 = first(value),
        结束年份 = last(year),
        结束值 = last(value),
        .groups = "drop"
      ) |>
      filter(起始值 > 0, 结束值 > 0) |>
      mutate(
        增长率 = round((结束值 / 起始值 - 1) * 100, 2)
      ) |>
      arrange(desc(增长率))
    
    DT::datatable(
      data,
      options = list(
        pageLength = 10,
        scrollX = TRUE,
        language = list(url = '//cdn.datatables.net/plug-ins/1.10.11/i18n/Chinese.json')
      ),
      rownames = FALSE
    ) |> formatRound(c('起始值', '结束值', '增长率'), digits = 2)
  })
  
  # ==========================================
  # 结构分析图表1：国家贡献
  # ==========================================
  
  output$structure_plot1 <- renderPlotly({
    data <- filtered_data() |>
      group_by(area) |>
      summarise(total_value = sum(value, na.rm = TRUE), .groups = "drop") |>
      filter(total_value > 0) |>
      arrange(desc(total_value)) |>
      slice_head(n = 10) |>
      mutate(
        # 简化国家名称，避免x坐标重叠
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
      need(nrow(data) > 0, "没有可用数据，请调整筛选条件")
    )
    
    p <- ggplot(data, aes(x = total_value, y = reorder(area_short, total_value))) +
      geom_col(fill = "#27ae60", alpha = 0.8) +
      labs(
        title = "Top 10 国家贡献",
        x = paste0("总产量 (", input$unit_type, ")"), 
        y = ""
      ) +
      scale_x_continuous(labels = comma) +
      custom_theme() +
      theme(
        axis.text.y = element_text(size = 10)  # 确保y轴标签清晰
      )
    
    ggplotly(p)
  })
  
  # ==========================================
  # 结构分析图表2：项目分布
  # ==========================================
  
  output$structure_plot2 <- renderPlotly({
    data <- filtered_data() |>
      group_by(item) |>
      summarise(total_value = sum(value, na.rm = TRUE), .groups = "drop") |>
      filter(total_value > 0) |>
      arrange(desc(total_value)) |>
      slice_head(n = 10) |>
      mutate(
        item_short = str_trunc(item, 15),  # 缩短项目名称
        percentage = round(total_value / sum(total_value) * 100, 1)
      )
    
    validate(
      need(nrow(data) > 0, "没有可用数据，请调整筛选条件")
    )
    
    # 修复：直接使用plot_ly创建饼图，避免ggplotly转换问题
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
        title = list(text = "项目分布饼图", font = list(size = 14)),
        showlegend = TRUE,
        legend = list(orientation = "v", x = 1.05, y = 0.5),
        margin = list(l = 50, r = 50, t = 50, b = 50)
      )
  })
  
  # ==========================================
  # 结构分析表格
  # ==========================================
  
  output$structure_table <- DT::renderDataTable({
    data <- filtered_data() |>
      group_by(area, item) |>
      summarise(total_value = sum(value, na.rm = TRUE), .groups = "drop") |>
      filter(total_value > 0) |>
      pivot_wider(names_from = item, values_from = total_value, values_fill = 0)
    
    validate(
      need(nrow(data) > 0, "没有可用数据，请调整筛选条件")
    )
    
    # 添加总和列（修复：使用across而不是select(data, ...)）
    data <- data |>
      mutate(总计 = rowSums(across(where(is.numeric)), na.rm = TRUE)) |>
      arrange(desc(总计))
    
    DT::datatable(
      data,
      options = list(
        pageLength = 10,
        scrollX = TRUE,
        language = list(url = '//cdn.datatables.net/plug-ins/1.10.11/i18n/Chinese.json')
      ),
      rownames = FALSE
    ) |> formatRound(columns = 2:ncol(data), digits = 0)
  })
  
  # ==========================================
  # 数据质量图表
  # ==========================================
  
  output$quality_plot <- renderPlotly({
    # 使用当前筛选的数据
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
      need(nrow(data) > 0, "没有可用数据，请调整筛选条件")
    )
    
    p <- ggplot(data, aes(x = year)) +
      geom_line(aes(y = completeness, color = "完整度"), linewidth = 1) +
      geom_point(aes(y = completeness, color = "完整度"), size = 2) +
      geom_line(aes(y = missing_rate, color = "缺失率"), linewidth = 1) +
      geom_point(aes(y = missing_rate, color = "缺失率"), size = 2) +
      labs(
        title = "数据完整度与缺失率趋势",
        subtitle = paste0("单位: ", input$unit_type, " | 蓝色：完整度，红色：缺失率"),
        x = "年份", 
        y = "百分比 (%)",
        color = "指标"
      ) +
      scale_color_manual(values = c("完整度" = "#3498db", "缺失率" = "#e74c3c")) +
      custom_theme() +
      theme(
        axis.text.x = element_text(angle = 45, hjust = 1, size = 10)
      ) +
      scale_x_continuous(breaks = scales::pretty_breaks(n = 10))
    
    ggplotly(p) |> 
      layout(
        hovermode = "x unified",
        xaxis = list(tickangle = -45)
      )
  })
  
  # ==========================================
  # 数据质量表格
  # ==========================================
  
  output$quality_table <- DT::renderDataTable({
    # 使用当前筛选的数据
    data <- df |>
      filter(year >= input$year_range[1] & year <= input$year_range[2]) |>
      filter(unit == input$unit_type) |>
      filter(area %in% input$countries) |>
      group_by(area) |>
      summarise(
        总观测数 = n(),
        缺失数 = sum(is.na(value)),
        完整度 = round((总观测数 - 缺失数) / 总观测数 * 100, 2),
        缺失率 = round(缺失数 / 总观测数 * 100, 2),
        平均值 = round(mean(value, na.rm = TRUE), 2),
        .groups = "drop"
      ) |>
      arrange(desc(完整度))
    
    validate(
      need(nrow(data) > 0, "没有可用数据，请调整筛选条件")
    )
    
    DT::datatable(
      data,
      options = list(
        pageLength = 10,
        scrollX = TRUE,
        language = list(url = '//cdn.datatables.net/plug-ins/1.10.11/i18n/Chinese.json')
      ),
      rownames = FALSE,
      caption = paste0("当前单位: ", input$unit_type)
    ) |> formatRound(c('完整度', '缺失率', '平均值'), digits = 2)
  })
  
  # ==========================================
  # 数据集概览页面（新增）
  # ==========================================
  
  # 基本信息 - 时间跨度
  output$dataset_time_span <- renderText({
    glue("{year_range[1]} - {year_range[2]} ({year_range[2] - year_range[1] + 1}年)")
  })
  
  # 基本信息 - 地理覆盖
  output$dataset_geo_coverage <- renderText({
    glue("{length(country_list)}个国家/地区")
  })
  
  # 基本信息 - 总观测数
  output$dataset_total_obs <- renderText({
    format(total_obs, big.mark = ",")
  })
  
  # 基本信息 - 有效数据
  output$dataset_valid_obs <- renderText({
    glue("{format(total_obs - missing_obs, big.mark = ',')} ({100 - missing_rate}%)")
  })
  
  # 按单位分类的项目组成（堆叠条形图）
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
      slice_head(n = 10) |>  # 每个单位只显示前10项
      ungroup()
    
    p <- ggplot(data, aes(x = reorder(unit, total_items), y = count, fill = item)) +
      geom_col(position = "stack") +
      coord_flip() +
      labs(
        title = "各单位类型的项目数量分布",
        subtitle = "每个单位显示前10个主要项目",
        x = "单位类型",
        y = "观测数量",
        fill = "项目"
      ) +
      scale_y_continuous(labels = comma) +
      custom_theme() +
      theme(legend.position = "none")  # 太多项目，隐藏图例
    
    ggplotly(p)
  })
  
  # 按单位分类的产量统计表
  output$unit_stats_table <- DT::renderDataTable({
    data <- df |>
      group_by(unit) |>
      summarise(
        项目数 = n_distinct(item),
        国家数 = n_distinct(area),
        观测数 = n(),
        有效数据 = sum(!is.na(value)),
        完整度 = round(有效数据 / 观测数 * 100, 1),
        平均值 = round(mean(value, na.rm = TRUE), 2),
        中位数 = round(median(value, na.rm = TRUE), 2),
        最大值 = round(max(value, na.rm = TRUE), 2),
        .groups = "drop"
      ) |>
      arrange(desc(观测数))
    
    DT::datatable(
      data,
      options = list(
        pageLength = 10,
        scrollX = TRUE,
        language = list(url = '//cdn.datatables.net/plug-ins/1.10.11/i18n/Chinese.json')
      ),
      rownames = FALSE,
      caption = "按单位类型的统计摘要"
    ) |>
      formatRound(c('平均值', '中位数', '最大值'), digits = 2) |>
      formatStyle('完整度', 
                  background = styleColorBar(c(0, 100), '#66bb6a'),
                  backgroundSize = '90% 80%',
                  backgroundRepeat = 'no-repeat',
                  backgroundPosition = 'center')
  })
  
  # 主要作物/畜牧产品列表（按单位分类）
  output$items_by_unit_table <- DT::renderDataTable({
    # 获取每个单位的前20个主要项目
    data <- df |>
      group_by(unit, item) |>
      summarise(
        总产量 = sum(value, na.rm = TRUE),
        观测数 = n(),
        国家数 = n_distinct(area),
        .groups = "drop"
      ) |>
      group_by(unit) |>
      arrange(desc(总产量)) |>
      slice_head(n = 20) |>
      mutate(排名 = row_number()) |>
      ungroup() |>
      select(单位 = unit, 排名, 项目 = item, 总产量, 观测数, 国家数) |>
      arrange(单位, 排名)
    
    DT::datatable(
      data,
      options = list(
        pageLength = 15,
        scrollX = TRUE,
        language = list(url = '//cdn.datatables.net/plug-ins/1.10.11/i18n/Chinese.json')
      ),
      filter = "top",
      rownames = FALSE,
      caption = "各单位类型的主要项目（按总产量排序，每个单位显示前20）"
    ) |>
      formatRound('总产量', digits = 0) |>
      formatStyle('排名',
                  background = styleColorBar(c(1, 20), '#e8f5e9'),
                  backgroundSize = '90% 80%',
                  backgroundRepeat = 'no-repeat',
                  backgroundPosition = 'center')
  })
  
  # 地区覆盖情况（按大洲分组）
  output$region_coverage_plot <- renderPlotly({
    # 简化：按国家名称判断主要区域
    data <- df |>
      distinct(area) |>
      mutate(
        region = case_when(
          str_detect(area, "China|India|Japan|Korea|Indonesia|Thailand|Vietnam|Malaysia|Philippines|Pakistan|Bangladesh") ~ "亚洲",
          str_detect(area, "United States|Canada|Mexico|Brazil|Argentina|Chile|Colombia|Peru") ~ "美洲",
          str_detect(area, "United Kingdom|Germany|France|Italy|Spain|Netherlands|Belgium|Poland|Ukraine|Russia") ~ "欧洲",
          str_detect(area, "Nigeria|Egypt|South Africa|Kenya|Ethiopia|Ghana|Tanzania") ~ "非洲",
          str_detect(area, "Australia|New Zealand") ~ "大洋洲",
          TRUE ~ "其他"
        )
      ) |>
      count(region, name = "国家数") |>
      arrange(desc(国家数))
    
    plot_ly(
      data,
      labels = ~region,
      values = ~国家数,
      type = "pie",
      textposition = "inside",
      textinfo = "label+percent+value",
      hoverinfo = "text",
      text = ~paste(region, "<br>", 国家数, "个国家"),
      marker = list(
        colors = c("#66bb6a", "#81c784", "#a5d6a7", "#c8e6c9", "#e8f5e9", "#f1f8e9"),
        line = list(color = "white", width = 2)
      )
    ) |>
      layout(
        title = list(text = "数据覆盖的地区分布", font = list(size = 14)),
        showlegend = TRUE,
        legend = list(orientation = "v", x = 1.05, y = 0.5)
      )
  })
  
  # 数据量分布（按年份）
  output$data_volume_plot <- renderPlotly({
    data <- df |>
      group_by(year) |>
      summarise(
        总观测数 = n(),
        有效数据 = sum(!is.na(value)),
        缺失数据 = sum(is.na(value)),
        .groups = "drop"
      )
    
    p <- ggplot(data, aes(x = year)) +
      geom_area(aes(y = 有效数据, fill = "有效数据"), alpha = 0.7) +
      geom_area(aes(y = 缺失数据, fill = "缺失数据"), alpha = 0.5) +
      labs(
        title = "数据量随时间的分布",
        subtitle = "蓝色：有效数据，红色：缺失数据",
        x = "年份",
        y = "观测数量",
        fill = "数据类型"
      ) +
      scale_y_continuous(labels = comma) +
      scale_fill_manual(values = c("有效数据" = "#66bb6a", "缺失数据" = "#e74c3c")) +
      custom_theme() +
      theme(axis.text.x = element_text(angle = 45, hjust = 1, size = 9))
    
    ggplotly(p)
  })
  
  # ==========================================
  # 数据浏览表格
  # ==========================================
  
  output$data_table <- DT::renderDataTable({
    data <- filtered_data() |>
      select(
        国家 = area, 
        项目 = item, 
        指标 = element,
        年份 = year, 
        数值 = value, 
        单位 = unit
      ) |>
      arrange(desc(数值))
    
    DT::datatable(
      data,
      options = list(
        pageLength = 20,
        scrollX = TRUE,
        language = list(url = '//cdn.datatables.net/plug-ins/1.10.11/i18n/Chinese.json')
      ),
      filter = "top",
      rownames = FALSE,
      caption = paste0("当前单位: ", input$unit_type)
    ) |> formatRound('数值', digits = 2)
  })
  
  # ==========================================
  # 下载数据
  # ==========================================
  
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
# 7. 运行应用
# ============================================================================

cat("\n启动Shiny应用...\n")
cat("应用将在浏览器中自动打开\n")
cat("按 Ctrl+C 或 Esc 停止应用\n\n")

shinyApp(ui = ui, server = server)
