# 🚀 快速开始指南 / Quick Start Guide

## 中文版

### 最快 5 分钟上手

#### 步骤 1：安装 R 环境
如果您还没有安装 R，请访问 [CRAN](https://cran.r-project.org/) 下载并安装 R（推荐安装 RStudio）。

#### 步骤 2：克隆项目
```bash
git clone https://github.com/HIT-JimmyXiao/FAO-Production-Analysis.git
cd FAO-Production-Analysis
```

#### 步骤 3：安装依赖
在 R 控制台中运行：
```r
install.packages(c("shiny", "tidyverse", "plotly", "DT", "janitor", "scales", "glue", "stringr", "RColorBrewer"))
```

#### 步骤 4：运行应用
```r
# 中文版
shiny::runApp("app.R")

# 或英文版
shiny::runApp("app_eng.R")
```

浏览器会自动打开应用！🎉

### 常见问题

**Q: 应用启动很慢？**
A: 数据文件较大（150MB），首次加载需要 10-30 秒，请耐心等待。

**Q: 找不到数据文件？**
A: 确保 CSV 数据文件与 `app.R` 在同一目录下。

**Q: 包安装失败？**
A: 尝试更换 CRAN 镜像：
```r
options(repos = c(CRAN = "https://cloud.r-project.org/"))
install.packages("包名")
```

---

## English Version

### Get Started in 5 Minutes

#### Step 1: Install R Environment
If you haven't installed R yet, visit [CRAN](https://cran.r-project.org/) to download and install R (RStudio is recommended).

#### Step 2: Clone the Project
```bash
git clone https://github.com/HIT-JimmyXiao/FAO-Production-Analysis.git
cd FAO-Production-Analysis
```

#### Step 3: Install Dependencies
Run in R console:
```r
install.packages(c("shiny", "tidyverse", "plotly", "DT", "janitor", "scales", "glue", "stringr", "RColorBrewer"))
```

#### Step 4: Run the Application
```r
# Chinese version
shiny::runApp("app.R")

# Or English version
shiny::runApp("app_eng.R")
```

The browser will automatically open the app! 🎉

### FAQ

**Q: App starts slowly?**
A: The data file is large (150MB), initial loading takes 10-30 seconds, please be patient.

**Q: Can't find data files?**
A: Make sure CSV data files are in the same directory as `app.R`.

**Q: Package installation fails?**
A: Try changing CRAN mirror:
```r
options(repos = c(CRAN = "https://cloud.r-project.org/"))
install.packages("package_name")
```

---

<p align="center">
  <i>需要帮助？</i> <a href="https://github.com/HIT-JimmyXiao/FAO-Production-Analysis/issues">提交 Issue</a>
  <br/>
  <i>Need help?</i> <a href="https://github.com/HIT-JimmyXiao/FAO-Production-Analysis/issues">Submit an Issue</a>
</p>

