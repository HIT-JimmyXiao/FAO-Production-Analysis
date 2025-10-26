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
        <b>简体中文</b> |
        <a href="https://github.com/HIT-JimmyXiao/FAO-Production-Analysis/blob/main/README_EN.md">English</a>
    </p>
</h4>

## 📋 项目简介

**FAO 作物与畜牧业产量分析仪表板**是一个基于 R Shiny 开发的交互式数据可视化平台，用于分析和探索联合国粮农组织（FAO）的全球农业生产数据。该系统提供直观的数据筛选、多维度趋势分析、结构对比和数据质量评估功能，帮助研究人员、政策制定者和农业从业者深入了解全球农业生产格局。

🌾 **主题设计**：采用绿色农业主题设计，呼应"芒种节气·农业丰收"的文化内涵。

## ✨ 核心功能

### 🌾 总览分析
- **全球生产趋势**：1961-2023年全球农业生产总量变化趋势
- **Top 10 项目排名**：主要作物和畜牧产品产量排名
- **交互式数据表格**：按国家和项目查看详细生产数据

![总览页面](visualization/微信图片_20251026230936_45_89.png)

### 📈 趋势分析
- **多国趋势对比**：支持同时对比多个国家的生产趋势
- **增长率分析**：计算并展示各国各项目的增长率（CAGR）
- **可选趋势线**：支持显示/隐藏趋势线和对数刻度

![趋势分析页面](visualization/微信图片_20251026231003_46_89.png)

### 🥧 结构分析
- **国家贡献对比**：Top 10 国家产量贡献横向对比
- **项目分布饼图**：直观展示各项目产量占比
- **结构交叉表**：国家×项目的详细产量矩阵

### ✅ 数据质量评估
- **完整度趋势**：跨年度数据完整度和缺失率变化
- **国家级质量统计**：按国家统计观测数、缺失值和完整度
- **质量评分**：直观的数据质量评分和建议

![数据质量页面](visualization/微信图片_20251026231033_47_89.png)

### 📊 数据集概览
- **基本信息**：数据来源、时间跨度、地理覆盖、观测数统计
- **按单位分类的项目组成**：各单位类型（吨、公顷、头数等）的项目分布
- **产量统计**：各单位类型的统计摘要（观测数、完整度、平均值等）
- **主要作物/畜牧产品列表**：按单位分类的Top 20项目排名
- **数据量分布**：按年份展示有效数据和缺失数据的变化

![数据集概览页面](visualization/微信图片_20251026231129_49_89.png)

### 🔍 数据浏览
- **原始数据查看**：支持分页、搜索和排序的完整数据表格
- **实时筛选**：根据侧边栏设置实时更新数据

### 📥 数据导出
- **图表下载**：一键下载当前图表为PNG格式
- **数据下载**：导出筛选后的数据为CSV格式

## 🔄 系统架构

```mermaid
flowchart TD
    A[FAO 原始数据] --> B[数据加载与清洗]
    B --> C[janitor::clean_names]
    C --> D[长表转换 pivot_longer]
    D --> E[有效组合验证]
    E --> F[Shiny 反应式数据]
    F --> G1[总览页面]
    F --> G2[趋势分析]
    F --> G3[结构分析]
    F --> G4[数据质量]
    F --> G5[数据集概览]
    F --> G6[数据浏览]
    G1 --> H[ggplot2 + plotly 可视化]
    G2 --> H
    G3 --> H
    G4 --> H
    G5 --> H
    H --> I[交互式仪表板]
    G6 --> J[DT 数据表]
    J --> I
```

## 🚀 快速开始

### 环境要求

- R >= 4.0.0
- RStudio（推荐）

### 安装步骤

1. **克隆仓库**
   ```bash
   git clone https://github.com/HIT-JimmyXiao/FAO-Production-Analysis.git
   cd FAO-Production-Analysis
   ```

2. **安装依赖包**
   
   在 R 控制台中运行：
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

3. **运行应用**

   **方法一：直接运行（推荐）**
   ```r
   # 中文版
   shiny::runApp("app.R")
   
   # 英文版
   shiny::runApp("app_eng.R")
   ```

   **方法二：使用 RStudio**
   - 打开 `app.R` 或 `app_eng.R`
   - 点击右上角的 "Run App" 按钮

4. **访问应用**
   
   浏览器会自动打开 `http://127.0.0.1:xxxx`

## 📁 项目结构

```
FAO-Production-Analysis/
├── app.R                                          # 中文版 Shiny 应用
├── app_eng.R                                      # 英文版 Shiny 应用
├── dataset_overview.md                            # 数据集说明文档
├── Production_Crops_Livestock_E_All_Data_NOFLAG.csv   # 主数据文件（无标记）
├── Production_Crops_Livestock_E_All_Data.csv      # 主数据文件（含标记）
├── Production_Crops_Livestock_E_AreaCodes.csv     # 国家/地区代码映射表
├── Production_Crops_Livestock_E_ItemCodes.csv     # 项目代码映射表
├── Production_Crops_Livestock_E_Elements.csv      # 指标元素映射表
├── Production_Crops_Livestock_E_Flags.csv         # 数据标记说明
├── visualization/                                 # 可视化截图
│   ├── 微信图片_20251026230936_45_89.png        # 总览页面
│   ├── 微信图片_20251026231003_46_89.png        # 趋势分析页面
│   ├── 微信图片_20251026231033_47_89.png        # 数据质量页面
│   ├── 微信图片_20251026231103_48_89.png        # 数据量分布图
│   └── 微信图片_20251026231129_49_89.png        # 数据集概览页面
├── README.md                                      # 中文说明文档
├── README_EN.md                                   # 英文说明文档
└── requirements.txt                               # R 包依赖清单
```

## 📊 数据说明

### 数据来源
- **来源**：联合国粮农组织统计数据库（FAOSTAT Production: Crops & Livestock）
- **链接**：https://www.fao.org/faostat/en/#data/QCL
- **时间跨度**：1961 - 2023（63年）
- **地理覆盖**：245 个国家/地区
- **观测数**：4,924,332 条（有效数据：3,962,193 条，完整度：80.46%）

### 数据内容
- **作物类**：主粮作物（玉米、小麦、水稻等）、经济作物（甘蔗、大豆、棉花等）、水果蔬菜等
- **畜牧类**：牲畜数量（牛、猪、羊、鸡等）、畜产品产量（肉类、蛋类、奶类等）
- **指标类型**：
  - 产量（Production，单位：吨）
  - 播种面积（Area harvested，单位：公顷）
  - 单位产量（Yield，单位：吨/公顷）
  - 存栏数量（Stocks，单位：头/只）

### 默认设置
- **国家**：中国、印度、美国、法国、英国
- **项目**：玉米、甘蔗、小麦、水稻、马铃薯
- **单位**：吨（t）
- **年份范围**：1993-2023（最近30年）

## 🎨 UI 设计特色

### 绿色农业主题
- **主色调**：绿色渐变（#2ecc71 → #27ae60）
- **背景**：浅绿色渐变（#f1f8e9 → #e8f5e9）
- **标题**：芒种节气·农业丰收
- **图标**：🌾 农业相关 emoji 图标

### 交互设计
- **智能筛选**：根据选择的单位类型自动过滤可用的国家和项目
- **动态更新**：所有图表和表格根据筛选条件实时更新
- **悬停提示**：plotly 交互式图表支持悬停查看详细数据
- **响应式布局**：适配不同屏幕尺寸

## 🔧 高级功能

### 智能默认选择
- 根据选择的单位类型（吨、公顷、头数等）自动选择对应的项目类型
- 优先显示全球产量前列的国家和作物

### 数据质量控制
- 缺失值统计和可视化
- 按国家和年份的完整度分析
- 数据质量评分和建议

### 国家名称简化
- 自动简化长国家名称（如 "United States of America" → "USA"）
- 避免图表标签重叠，提升可读性

## 📝 使用技巧

1. **筛选器优先**：先选择单位类型，系统会自动推荐相关的国家和项目
2. **多维对比**：可以同时选择多个国家和项目进行对比分析
3. **趋势线辅助**：勾选"显示趋势线"可以更清楚地看到长期趋势
4. **数据下载**：分析完成后可以下载图表和数据用于报告
5. **质量检查**：使用"数据质量"页面评估数据可靠性

## ⚠️ 注意事项

- 数据文件较大（约150MB），首次加载需要10-30秒
- 建议筛选条件不要过于宽泛，以免影响渲染速度
- 缺失数据已在分析中妥善处理（使用 `na.rm = TRUE`）
- 部分国家的早期数据可能缺失，请结合数据质量页面判断

## 📄 许可证

本项目采用 MIT 许可证开源。详见 [LICENSE](LICENSE) 文件。

## 🤝 贡献

欢迎通过 Issues 和 Pull Requests 贡献代码或提出建议。

### 贡献指南
1. Fork 本仓库
2. 创建特性分支 (`git checkout -b feature/AmazingFeature`)
3. 提交更改 (`git commit -m 'Add some AmazingFeature'`)
4. 推送到分支 (`git push origin feature/AmazingFeature`)
5. 开启 Pull Request

## 📚 引用

如果您在研究中使用了本项目，请按以下格式引用：

```bibtex
@misc{fao-production-analysis,
  author = {Jimmy Xiao},
  title = {FAO Crop & Livestock Production Analysis Dashboard},
  year = {2025},
  publisher = {GitHub},
  howpublished = {\url{https://github.com/HIT-JimmyXiao/FAO-Production-Analysis}}
}
```

## 🌟 致谢

- 数据来源：[联合国粮农组织（FAO）](https://www.fao.org/faostat/)
- 开发框架：[Shiny for R](https://shiny.posit.co/)
- 数据处理：[tidyverse](https://www.tidyverse.org/)
- 可视化：[plotly](https://plotly.com/r/)、[ggplot2](https://ggplot2.tidyverse.org/)

## 📧 联系方式

如有任何问题或建议，请通过以下方式联系：
- 📮 Email: xiao.jm44@qq.com
- 💬 GitHub Issues: https://github.com/HIT-JimmyXiao/FAO-Production-Analysis/issues
- 👨‍💻 GitHub: [@HIT-JimmyXiao](https://github.com/HIT-JimmyXiao)

---

<p align="center">
  <i>🌾 芒种时节种谷忙，数据洞察促丰收 🌾</i>
  <br/>
  <br/>
  Made with ❤️ by <a href="https://github.com/HIT-JimmyXiao">Jimmy Xiao</a> @ Harbin Institute of Technology
</p>

