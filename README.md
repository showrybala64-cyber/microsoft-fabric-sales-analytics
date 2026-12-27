# Microsoft Fabric Sales Analytics: End-to-End Data Platform

A complete data engineering project on **Microsoft Fabric**. A public CSV file goes in at one end and an interactive **Power BI dashboard** comes out at the other. Every step runs inside one Fabric workspace: ingestion with a Data Factory pipeline, transformation with PySpark and Dataflow Gen2, a star schema in a Fabric Warehouse, a Direct Lake semantic model, and a dashboard with a dynamic metric switch.

| | |
|---|---|
| **Data** | 32,718 order lines, 130 items, 12,387 customers, July 2019 to December 2021 |
| **Revenue** | $20.93M across about 16K orders |
| **Stack** | Fabric Data Factory, Lakehouse (OneLake, Delta), PySpark, Dataflow Gen2, Warehouse (T-SQL), Direct Lake, DAX, Power BI |

## Screenshots

**Workspace items** (pipeline, dataflow, Lakehouse, Warehouse, semantic model, report)

![Workspace items](docs/images/01-workspace-items.png)

**Pipeline `SalesAnalyticsIngest`**: Delete data, Copy data, Notebook, Dataflow

![Pipeline](docs/images/02-pipeline.png)

**Dataflow Gen2**: the customer name is split into first and last name

![Dataflow Gen2](docs/images/03-dataflow-gen2.png)

**Lakehouse `DataStaging_LakeHouse`** with the staging tables

![Lakehouse](docs/images/04-lakehouse-tables.png)

**Warehouse `LT_Reporting_DWH`**, schema `Sales`

![Warehouse](docs/images/05-warehouse-explorer.png)

**Semantic model `LT_SalesReporting`** (Direct Lake)

![Semantic model](docs/images/06-semantic-model.png)

## Architecture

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

## The data

`data/sales.csv` is the Microsoft Fabric sample sales dataset. One row is one line of one order.

| Column | Meaning |
|---|---|
| SalesOrderNumber, SalesOrderLineNumber | Order id and the line within the order |
| OrderDate | Date of the order |
| CustomerName, EmailAddress | The buyer |
| Item | Product name, like `Road-250 Red, 44` (model, color, frame size) |
| Quantity, UnitPrice, TaxAmount | Quantity is always 1 in this file, so units sold equals order lines |

Orders per year: 2019 has 1,201 lines (July to December only), 2020 has 2,733 and 2021 has 28,784. Total revenue is Quantity times UnitPrice, summed. Tax is a flat 8% of revenue.

## Data model (star schema in the Warehouse `LT_Reporting_DWH`, schema `Sales`)

| Table | One row is | Notes |
|---|---|---|
| `Fact_Sales` | One order line | 32,718 rows. Year and Month are stored as numbers. |
| `Dim_Customer` | One customer | 12,387 rows, key is the customer name |
| `Dim_Item` | One item | 130 rows, plus **ProductGroup** (7 groups) and **ProductModel** (40 models) |
| `Dim_Month` | One month | Month names, sorted by month number in the model |
| `Dim_Metric` | One metric | Revenue, Orders, Avg Unit Price. It drives the dashboard metric switch and has no relationship. |

Relationships in the semantic model (all one to many, single direction, dimension to fact): `Dim_Customer[CustomerID]`, `Dim_Item[ItemID]` and `Dim_Month[MonthNumber]` to the matching column in `Fact_Sales`.

## Repository layout

```
data/sales.csv                          the source data
notebook/sales_notebook.py              PySpark: CSV to Delta table
sql/01_create_schema_and_tables.sql     schema and all five tables
sql/02_staging_view.sql                 view over the Lakehouse table
sql/03_load_procedure.sql               stored procedure that loads the star schema
sql/04_run_load.sql                     run it once per year
sql/05_dim_item_enrichment.sql          ProductGroup and ProductModel
sql/06_data_checks.sql                  row counts and sanity checks
dax/measures.dax                        all measures, titles and tooltip measures
docs/images/                            screenshots
```

## How to recreate it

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

## The dashboard

- **Metric switch.** A **Category** slicer (`Dim_Metric[MetricName]`) switches the line chart, the Top 10 models chart and the product group chart between Revenue, Orders and Avg Unit Price, through the `Selected Metric` measure and a dynamic format string.
- **Dynamic titles.** Titles such as "Top 10 Models by Revenue, 2021" are built from the selected metric and the Year slicer (`Year Label`).
- **Report-page tooltips.** Hovering a chart shows a small tooltip page with the name, year and revenue, orders and average values.
- **KPI cards** (revenue, quantity, orders, customers, average unit price) ignore the slicers through Edit interactions, so they always show the totals.
- **Orders vs Revenue** combo chart ignores the metric switch and reacts only to Year and Month.
- **Top 10 models** and **product groups** replace the original item and customer charts. Ranking 130 color and size variants gave ties and noise, and most customers buy once.

## Lessons learned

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

## Credits

The pipeline design and the original schema, load procedure and sales file come from a public Microsoft Fabric end-to-end tutorial ([video](https://www.youtube.com/watch?v=tBkvwY1ShA0)). The sample data is Microsoft Fabric sample data. The scripts here are adapted from that work, with the fixes and the dashboard layer added in this project: `ProductGroup` and `ProductModel`, `Dim_Month`, `Dim_Metric`, the customer key fix, the staging view, the notebook write mode, the DAX measures and the dynamic dashboard.
