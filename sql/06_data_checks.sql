-- ============================================================
-- 06 - Checks to run any time
-- ============================================================

-- Fact rows: expect 32,718 rows and 32,718 unique order lines
SELECT COUNT(*) AS total_rows,
       COUNT(DISTINCT CONCAT(SalesOrderNumber, '-', SalesOrderLineNumber)) AS unique_lines
FROM Sales.Fact_Sales;

-- Rows per year: expect 2019 = 1,201, 2020 = 2,733, 2021 = 28,784
SELECT [Year], COUNT(*) AS lines FROM Sales.Fact_Sales GROUP BY [Year] ORDER BY [Year];

-- Customers: total rows must equal distinct IDs (expect 12,387 and 12,387)
SELECT COUNT(*) AS total_rows, COUNT(DISTINCT CustomerID) AS distinct_ids
FROM Sales.Dim_Customer;

-- Items: expect 130, none without a group or model
SELECT COUNT(*) AS items,
       SUM(CASE WHEN ProductGroup IS NULL OR ProductModel IS NULL THEN 1 ELSE 0 END) AS missing
FROM Sales.Dim_Item;

-- Which months does each year cover? (data runs Jul 2019 to Dec 2021)
SELECT [Year], MIN([Month]) AS first_month, MAX([Month]) AS last_month,
       COUNT(DISTINCT [Month]) AS months
FROM Sales.Fact_Sales GROUP BY [Year];
