<p align="center">
  <img src="https://img.shields.io/badge/FAO%20Crop%20%26%20Livestock-Production%20Analysis%20Dashboard-2ecc71" alt="FAO Crop & Livestock Production Analysis Dashboard" width="600"/>
  <br/>
  <br/>
</p>

<p align="center">
    <a href="https://github.com/HIT-JimmyXiao/FAO-Production-Analysis/blob/main/LICENSE"><img alt="License" src="https://img.shields.io/badge/license-MIT-green"></a>
    <a href="https://github.com/HIT-JimmyXiao/FAO-Production-Analysis/releases"><img alt="Release" src="https://img.shields.io/badge/version-1.0.0-blue"></a>
    <a href="https://shiny.posit.co/"><img alt="Shiny" src="https://img.shields.io/badge/Shiny-R-blue"></a>
    <a href="https://www.r-project.org/"><img alt="R" src="https://img.shields.io/badge/R-4.0%2B-blue"></a>
</p>

<h4 align="center">
    <p>
        <a href="https://github.com/HIT-JimmyXiao/FAO-Production-Analysis/blob/main/README.md">简体中文</a> |
        <b>English</b>
    </p>
</h4>

## 📋 Project Overview

**FAO Crop & Livestock Production Analysis Dashboard** is an interactive data visualization platform built with R Shiny, designed to analyze and explore global agricultural production data from the Food and Agriculture Organization (FAO) of the United Nations. The system provides intuitive data filtering, multi-dimensional trend analysis, structural comparison, and data quality assessment capabilities, helping researchers, policymakers, and agricultural practitioners gain deep insights into global agricultural production patterns.

🌾 **Theme Design**: Features a green agricultural theme design, echoing the cultural significance of "Mangzhong Solar Term · Agricultural Harvest".

## ✨ Core Features

### 🌾 Overview Analysis
- **Global Production Trends**: Track worldwide agricultural production trends from 1961 to 2023
- **Top 10 Item Rankings**: Major crop and livestock product production rankings
- **Interactive Data Tables**: View detailed production data by country and item

![Overview Page](visualization/微信图片_20251026230936_45_89.png)

### 📈 Trend Analysis
- **Multi-Country Trend Comparison**: Compare production trends across multiple countries simultaneously
- **Growth Rate Analysis**: Calculate and display growth rates (CAGR) for each country and item
- **Optional Trend Lines**: Support for showing/hiding trend lines and logarithmic scales

![Trend Analysis Page](visualization/微信图片_20251026231003_46_89.png)

### 🥧 Structure Analysis
- **Country Contribution Comparison**: Horizontal comparison of Top 10 country production contributions
- **Item Distribution Pie Chart**: Intuitive visualization of production share by item
- **Structure Cross-Table**: Detailed production matrix by country × item

### ✅ Data Quality Assessment
- **Completeness Trends**: Track data completeness and missing rate changes across years
- **Country-Level Quality Statistics**: Statistics on observations, missing values, and completeness by country
- **Quality Scoring**: Intuitive data quality scores and recommendations

![Data Quality Page](visualization/微信图片_20251026231033_47_89.png)

### 📊 Dataset Overview
- **Basic Information**: Data source, time span, geographic coverage, and observation statistics
- **Item Composition by Unit**: Distribution of items by unit type (tonnes, hectares, heads, etc.)
- **Production Statistics**: Statistical summary by unit type (observations, completeness, average values, etc.)
- **Main Crops/Livestock Products**: Top 20 item rankings by unit classification
- **Data Volume Distribution**: Display changes in valid and missing data by year

![Dataset Overview Page](visualization/微信图片_20251026231129_49_89.png)

### 🔍 Data Browser
- **Raw Data Viewing**: Complete data table supporting pagination, search, and sorting
- **Real-Time Filtering**: Data updates in real-time based on sidebar settings

### 📥 Data Export
- **Chart Download**: One-click download of current chart as PNG format
- **Data Download**: Export filtered data as CSV format

## 🔄 System Architecture

```mermaid
flowchart TD
    A[FAO Raw Data] --> B[Data Loading & Cleaning]
    B --> C[janitor::clean_names]
    C --> D[Wide to Long Conversion pivot_longer]
    D --> E[Valid Combination Validation]
    E --> F[Shiny Reactive Data]
    F --> G1[Overview Page]
    F --> G2[Trend Analysis]
    F --> G3[Structure Analysis]
    F --> G4[Data Quality]
    F --> G5[Dataset Overview]
    F --> G6[Data Browser]
    G1 --> H[ggplot2 + plotly Visualization]
    G2 --> H
    G3 --> H
    G4 --> H
    G5 --> H
    H --> I[Interactive Dashboard]
    G6 --> J[DT DataTables]
    J --> I
```

## 🚀 Quick Start

### Requirements

- R >= 4.0.0
- RStudio (recommended)

### Installation Steps

1. **Clone the Repository**
   ```bash
   git clone https://github.com/HIT-JimmyXiao/FAO-Production-Analysis.git
   cd FAO-Production-Analysis
   ```

2. **Install Dependencies**
   
   Run in R console:
   ```r
   install.packages(c(
     "shiny",
     "tidyverse",
     "plotly",
     "DT",
     "janitor",
     "scales",
     "glue",
     "stringr",
     "RColorBrewer"
   ))
   ```

3. **Run the Application**

   **Method 1: Direct Run (Recommended)**
   ```r
   # Chinese version
   shiny::runApp("app.R")
   
   # English version
   shiny::runApp("app_eng.R")
   ```

   **Method 2: Using RStudio**
   - Open `app.R` or `app_eng.R`
   - Click the "Run App" button in the upper right corner

4. **Access the Application**
   
   The browser will automatically open at `http://127.0.0.1:xxxx`

## 📁 Project Structure

```
FAO-Production-Analysis/
├── app.R                                          # Chinese version Shiny app
├── app_eng.R                                      # English version Shiny app
├── dataset_overview.md                            # Dataset documentation
├── Production_Crops_Livestock_E_All_Data_NOFLAG.csv   # Main data file (no flags)
├── Production_Crops_Livestock_E_All_Data.csv      # Main data file (with flags)
├── Production_Crops_Livestock_E_AreaCodes.csv     # Country/region code mapping
├── Production_Crops_Livestock_E_ItemCodes.csv     # Item code mapping
├── Production_Crops_Livestock_E_Elements.csv      # Element mapping
├── Production_Crops_Livestock_E_Flags.csv         # Flag descriptions
├── visualization/                                 # Visualization screenshots
│   ├── 微信图片_20251026230936_45_89.png        # Overview page
│   ├── 微信图片_20251026231003_46_89.png        # Trend analysis page
│   ├── 微信图片_20251026231033_47_89.png        # Data quality page
│   ├── 微信图片_20251026231103_48_89.png        # Data volume distribution
│   └── 微信图片_20251026231129_49_89.png        # Dataset overview page
├── README.md                                      # Chinese documentation
├── README_EN.md                                   # English documentation
└── requirements.txt                               # R package dependencies
```

## 📊 Data Description

### Data Source
- **Source**: Food and Agriculture Organization Corporate Statistical Database (FAOSTAT Production: Crops & Livestock)
- **Link**: https://www.fao.org/faostat/en/#data/QCL
- **Time Span**: 1961 - 2023 (63 years)
- **Geographic Coverage**: 245 countries/regions
- **Observations**: 4,924,332 records (Valid data: 3,962,193, Completeness: 80.46%)

### Data Content
- **Crops**: Staple crops (maize, wheat, rice, etc.), cash crops (sugar cane, soybeans, cotton, etc.), fruits and vegetables, etc.
- **Livestock**: Animal stocks (cattle, pigs, sheep, chickens, etc.), livestock products (meat, eggs, dairy, etc.)
- **Indicator Types**:
  - Production (Unit: tonnes)
  - Area harvested (Unit: hectares)
  - Yield (Unit: tonnes/hectare)
  - Stocks (Unit: heads/animals)

### Default Settings
- **Countries**: China, India, United States of America, France, United Kingdom
- **Items**: Maize (corn), Sugar cane, Wheat, Rice, Potatoes
- **Unit**: tonnes (t)
- **Year Range**: 1993-2023 (last 30 years)

## 🎨 UI Design Features

### Green Agricultural Theme
- **Primary Colors**: Green gradient (#2ecc71 → #27ae60)
- **Background**: Light green gradient (#f1f8e9 → #e8f5e9)
- **Title**: Mangzhong Solar Term · Agricultural Harvest
- **Icons**: 🌾 Agriculture-related emoji icons

### Interactive Design
- **Smart Filtering**: Automatically filters available countries and items based on selected unit type
- **Dynamic Updates**: All charts and tables update in real-time based on filter conditions
- **Hover Tooltips**: Plotly interactive charts support hovering to view detailed data
- **Responsive Layout**: Adapts to different screen sizes

## 🔧 Advanced Features

### Intelligent Default Selection
- Automatically selects corresponding item types based on selected unit type (tonnes, hectares, heads, etc.)
- Prioritizes displaying countries and crops with top global production

### Data Quality Control
- Missing value statistics and visualization
- Completeness analysis by country and year
- Data quality scoring and recommendations

### Country Name Simplification
- Automatically shortens long country names (e.g., "United States of America" → "USA")
- Avoids chart label overlap, improving readability

## 📝 Usage Tips

1. **Filters First**: Select the unit type first, the system will automatically recommend relevant countries and items
2. **Multi-Dimensional Comparison**: Select multiple countries and items simultaneously for comparative analysis
3. **Trend Line Assistance**: Check "Show Trend Line" to see long-term trends more clearly
4. **Data Download**: Download charts and data for reports after analysis
5. **Quality Check**: Use the "Data Quality" page to assess data reliability

## ⚠️ Important Notes

- Data files are large (~150MB), initial loading takes 10-30 seconds
- Avoid overly broad filter conditions to prevent slow rendering
- Missing data has been properly handled in analysis (using `na.rm = TRUE`)
- Early data for some countries may be missing, please refer to the data quality page for assessment

## 📄 License

This project is licensed under the MIT License. See the [LICENSE](LICENSE) file for details.

## 🤝 Contributions

Contributions through Issues and Pull Requests are welcome.

### Contribution Guidelines
1. Fork this repository
2. Create your feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit your changes (`git commit -m 'Add some AmazingFeature'`)
4. Push to the branch (`git push origin feature/AmazingFeature`)
5. Open a Pull Request

## 📚 Citation

If you use this project in your research, please cite it as follows:

```bibtex
@misc{fao-production-analysis,
  author = {Jimmy Xiao},
  title = {FAO Crop & Livestock Production Analysis Dashboard},
  year = {2025},
  publisher = {GitHub},
  howpublished = {\url{https://github.com/HIT-JimmyXiao/FAO-Production-Analysis}}
}
```

## 🌟 Acknowledgments

- Data Source: [Food and Agriculture Organization (FAO)](https://www.fao.org/faostat/)
- Development Framework: [Shiny for R](https://shiny.posit.co/)
- Data Processing: [tidyverse](https://www.tidyverse.org/)
- Visualization: [plotly](https://plotly.com/r/), [ggplot2](https://ggplot2.tidyverse.org/)

## 📧 Contact

For any questions or suggestions, please contact:
- 📮 Email: xiao.jm44@qq.com
- 💬 GitHub Issues: https://github.com/HIT-JimmyXiao/FAO-Production-Analysis/issues
- 👨‍💻 GitHub: [@HIT-JimmyXiao](https://github.com/HIT-JimmyXiao)

---

<p align="center">
  <i>🌾 Mangzhong Season Plants the Seeds, Data Insights Harvest Success 🌾</i>
  <br/>
  <br/>
  Made with ❤️ by <a href="https://github.com/HIT-JimmyXiao">Jimmy Xiao</a> @ Harbin Institute of Technology
</p>

