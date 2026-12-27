# 📈 Microsoft Fabric Sales Analytics

**32,718 order lines. $20.93M revenue. One Fabric workspace from raw CSV to a dynamic Power BI dashboard.**

An end-to-end data engineering project on **Microsoft Fabric**: a Data Factory pipeline ingests a CSV, PySpark and Dataflow Gen2 clean it, a Warehouse holds a star schema, a Direct Lake semantic model sits on top, and a Power BI report switches between Revenue, Orders and Average Unit Price with one slicer.

![Sales Analytics Dashboard](docs/images/dashboard.png)

## 📊 Project at a Glance

| 🧾 Order lines | 👥 Customers | 🛒 Orders | 💰 Revenue | 🏷️ Avg Unit Price |
|---|---|---|---|---|
| 32,718 | 12,387 | 16,459 | $20.93M | $639.65 |

| Layer | Fabric item | What it does |
|---|---|---|
| 📥 Ingest | Data Factory pipeline `SalesAnalyticsIngest` | Delete old files, copy `sales.csv` from GitHub, run the notebook, run the dataflow |
| ⚙️ Transform | PySpark notebook and Dataflow Gen2 | Add Year and Month, split the customer name |
| 🗄️ Store | Lakehouse and Warehouse | Delta tables for staging, star schema for reporting |
| 🧠 Model | Direct Lake semantic model | Relationships and DAX measures, no data copy |
| 📊 Report | Power BI report | Metric switch, dynamic titles, tooltip pages |

**Stack:** Fabric Data Factory, Lakehouse (OneLake, Delta), PySpark, Dataflow Gen2, Warehouse (T-SQL), Direct Lake, DAX, Power BI

## 📌 Business Questions

- How much revenue, how many orders and customers, and what average price per unit?
- How did sales change from 2019 to 2021, and which months are strongest?
- Which product models and product groups earn the most?
- Is revenue growth driven by more orders or by higher prices?

## 💡 Key Insights

- 📅 **Revenue keeps growing:** $3.86M in 2019 (July to December only), $6.37M in 2020 and $10.69M in 2021, which is 68% above 2020.
- 📈 **2021 builds through the year:** monthly revenue rises from $0.53M in January to a peak of $1.67M in November.
- 🚲 **Road Bikes lead:** 57.3% of all revenue ($12.0M), then Mountain Bikes (31.8%) and Touring Bikes (8.4%). Clothing, tires, accessories and helmets together are about 2.5%.
- 🥇 **Top models:** Road-150 is the top model overall ($5.55M). In 2021 alone Mountain-200 leads with $4.0M.
- 🛒 **Orders and revenue move together:** in 2021 orders climb from 298 in January to 2,030 in November, so growth comes mostly from volume. The average order is about $1,272.
- ⚠️ **Data caveats:** every line has quantity 1, tax is a flat 8%, and 2019 and 2020 contain only bikes, so year-over-year product mix comparisons are not like for like.

## 🏗️ Architecture

```mermaid
flowchart LR
    A["sales.csv on GitHub"] --> B["Pipeline: SalesAnalyticsIngest"]
    B -->|"Copy data"| C["Lakehouse Files<br/>SourceFilesSales"]
    C --> D["PySpark notebook<br/>adds Year and Month"]
    D --> E["Delta table<br/>Sales_Data"]
    E --> F["Dataflow Gen2<br/>splits customer name"]
    F --> G["Delta table<br/>new_sales_data_2"]
    G --> H["Warehouse view<br/>Sales.Staging_SalesData"]
    H --> I["Stored procedure<br/>loads the star schema"]
    I --> J["Fact_Sales + Dim_Customer<br/>Dim_Item + Dim_Month"]
    J --> K["Semantic model<br/>Direct Lake"]
    K --> L["Power BI dashboard"]
```

## 🛠️ What I Built

| Step | Details |
|---|---|
| 📥 Ingestion | Pipeline with four linked activities: Delete data, Copy data (HTTP source), Notebook, Dataflow |
| 🧹 Cleaning | PySpark adds Year and Month; Dataflow Gen2 splits the customer name into first and last name |
| 🗄️ Star schema | `Fact_Sales` plus `Dim_Customer`, `Dim_Item`, `Dim_Month`, `Dim_Metric`, loaded by a stored procedure, one year at a time |
| 🏷️ Product roll-ups | Added `ProductGroup` (7 groups) and `ProductModel` (40 models) to `Dim_Item`, because ranking 130 color and size variants gave noisy charts |
| 🧮 DAX | Base measures, a `Selected Metric` SWITCH measure, dynamic titles and tooltip measures |
| 🎛️ Dashboard | Category slicer, Year slicer, KPI cards, trend chart, orders vs revenue combo, top 10 models, revenue by product group, three tooltip pages |

**Why `Dim_Metric` is a real table:** Direct Lake models cannot have calculated tables or columns, so the metric list lives in the Warehouse and a `SWITCH` measure reads the slicer.

## 🗺️ Data Model

Star schema in the Warehouse `LT_Reporting_DWH`, schema `Sales`.

| Table | One row is | Notes |
|---|---|---|
| `Fact_Sales` | One order line | 32,718 rows, Year and Month stored as numbers |
| `Dim_Customer` | One customer | 12,387 rows, key is the customer name |
| `Dim_Item` | One item | 130 rows, plus `ProductGroup` and `ProductModel` |
| `Dim_Month` | One month | `MonthNumber` and `Months`, sorted by month number |
| `Dim_Metric` | One metric | Revenue, Orders, Avg Unit Price. No relationship, it only drives the switch |

All relationships are one to many, single direction, from the dimension to `Fact_Sales`.

![Semantic model](docs/images/06-semantic-model.png)

## 🖼️ Build Screenshots

**Workspace items**

![Workspace items](docs/images/01-workspace-items.png)

**Pipeline `SalesAnalyticsIngest`**

![Pipeline](docs/images/02-pipeline.png)

**Dataflow Gen2: split the customer name**

![Dataflow Gen2](docs/images/03-dataflow-gen2.png)

**Lakehouse staging tables**

![Lakehouse](docs/images/04-lakehouse-tables.png)

**Warehouse `Sales` schema**

![Warehouse](docs/images/05-warehouse-explorer.png)

## ▶️ How to Recreate It

You need a Fabric capacity. If the free Fabric trial is not available for your account, an **F2 capacity** works (about $0.36 per hour while running, so **pause it when you stop**).

1. **Workspace and Lakehouse.** Create a workspace on your capacity (this project used `Fabrics_Sales_Project`) and a Lakehouse named `DataStaging_LakeHouse`.
2. **Host the file.** Put `data/sales.csv` in a public GitHub repo (this one works). The raw URL base is `https://raw.githubusercontent.com/<you>/<repo>/main/` and the relative path is `data/sales.csv`.
3. **Pipeline `SalesAnalyticsIngest`** with four activities joined by On completion links:
   1. **Delete data**: delete `*.csv` (wildcard, recursive) in `Files/SourceFilesSales`, so a second run never leaves two copies.
   2. **Copy data**: source is an HTTP connection (CSV, first row is the header); destination is `DataStaging_LakeHouse`, as a file in `Files/SourceFilesSales`. Make sure the destination points at your existing Lakehouse, because creating the connection inside the activity can make a new, empty Lakehouse.
   3. **Notebook**: runs the notebook in step 4.
   4. **Dataflow**: runs the dataflow in step 5.
4. **Notebook.** Paste `notebook/sales_notebook.py` cell by cell and attach the Lakehouse. It adds Year and Month and saves the Delta table `Sales_Data`. It uses `overwrite`, so it is safe to re-run.
5. **Dataflow Gen2.** Get data from the Lakehouse table, select `CustomerName`, then Transform, Split column, By delimiter (space, each occurrence, 2 columns), and rename the results to `FirstName` and `LastName`. Set the destination to the Lakehouse with the update method **Replace** (without a destination the dataflow runs and writes nothing). Publish it, then add it to the pipeline. The output table is `new_sales_data_2`.
6. **Run the pipeline once**, then check the Lakehouse for the table `new_sales_data_2`.
7. **Warehouse.** Create a Warehouse `LT_Reporting_DWH` and run the files in `sql/` in order, one at a time: 01, 02, 03, 04, 05, then 06 to check the results.
8. **Semantic model.** In the Warehouse choose New semantic model, name it `LT_SalesReporting`, and select `Fact_Sales`, `Dim_Customer`, `Dim_Item`, `Dim_Month` and `Dim_Metric` (not the view). Create the relationships above, rename `Dim_Month[MonthName]` to `Months`, and set Sort by column to `MonthNumber`. Add the measures from `dax/measures.dax`.
9. **Report.** Build the dashboard described below on `LT_SalesReporting`.

## 🧠 Lessons Learned

| Problem | Cause | Fix |
|---|---|---|
| Totals were doubled | The notebook used `append` and the procedure was run twice | `overwrite` in the notebook, `DISTINCT` in the view, truncate before reloading |
| "Error fetching data" on customer charts | Some customers have two emails, so the key (the name) was not unique | One row per customer in the procedure |
| Month axis showed 1, 2, 3 | Only the number exists in the fact table | `Dim_Month` plus Sort by column |
| No field parameter or calculated table | Direct Lake does not allow them | A `Dim_Metric` table plus a `SWITCH` measure |
| Corrupted label formats ("$1,668,735K") | Comma scaling in a dynamic format string did not work | Plain format strings, display units set on each chart |
| Relationships disappeared after a model refresh | Direct Lake model refresh | Re-create the relationship and check the Model view |
| Table previews looked incomplete | Previews show only 1,000 rows | Always check counts with a query |

Habits that paid off: check row counts and distinct counts after every load, make every load safe to re-run, and pause the capacity when you are done.

Habits that paid off: check row counts and distinct counts after every load, make every load safe to re-run, and pause the capacity when you are done.

## 📂 Repository

| Path | Contents |
|---|---|
| `data/sales.csv` | Source data (Microsoft Fabric sample sales data) |
| `notebook/sales_notebook.py` | PySpark: CSV to Delta table |
| `sql/01_create_schema_and_tables.sql` | Schema and all five tables |
| `sql/02_staging_view.sql` | View over the Lakehouse table |
| `sql/03_load_procedure.sql` | Stored procedure that loads the star schema |
| `sql/04_run_load.sql` | Run the load once per year |
| `sql/05_dim_item_enrichment.sql` | `ProductGroup` and `ProductModel` |
| `sql/06_data_checks.sql` | Row counts and sanity checks |
| `dax/measures.dax` | All measures, titles and tooltip measures |
| `docs/images/` | Dashboard and build screenshots |

## 🙏 Credits

The pipeline design, original schema and load procedure, and the sample sales file come from a public Microsoft Fabric end-to-end tutorial. The scripts here are adapted from it, with these additions: `ProductGroup` and `ProductModel`, `Dim_Month`, `Dim_Metric`, the one-row-per-customer fix, the staging view, the notebook write mode, the DAX measures and the dynamic dashboard.

## 👤 About Me

**Lourdu Bala Showry Kata**
M.S. Information Systems (Data Analytics), Central Michigan University | GPA 3.98

Built as a learning project.
