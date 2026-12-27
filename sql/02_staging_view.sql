-- ============================================================
-- 02 - Staging view over the Lakehouse table
-- Run in: Warehouse > New SQL query
-- Prerequisite: the pipeline has run once, so the dataflow has written
-- the table [new_sales_data_2] to the Lakehouse DataStaging_LakeHouse.
--
-- UPDATED compared with the tutorial (a plain SELECT *):
--   * CONCAT rebuilds CustomerName, which the dataflow split removed
--   * DISTINCT removes duplicate rows caused by re-running the notebook
--   * CAST turns the text date into a real DATE
-- ============================================================

CREATE OR ALTER VIEW Sales.Staging_SalesData AS
SELECT DISTINCT
       SalesOrderNumber,
       SalesOrderLineNumber,
       CAST(OrderDate AS DATE) AS OrderDate,
       CONCAT(FirstName, ' ', LastName) AS CustomerName,
       FirstName,
       LastName,
       EmailAddress,
       Item,
       Quantity,
       UnitPrice,
       TaxAmount,
       YEAR(CAST(OrderDate AS DATE))  AS [Year],
       MONTH(CAST(OrderDate AS DATE)) AS [Month]
FROM [DataStaging_LakeHouse].[dbo].[new_sales_data_2];
