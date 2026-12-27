-- ============================================================
-- 03 - Stored procedure that loads the dimensions and the fact table
-- Run in: Warehouse > New SQL query
-- Adapted from the tutorial's procedure. It now reads from the view
-- Sales.Staging_SalesData (02_staging_view.sql).
--
-- UPDATED: the tutorial matches customers on name + email. In this data there are 12,427 name+email pairs but only 12,387 distinct names,
-- so some customers have two emails,
-- and CustomerID is the name, so the model got duplicate keys and the customer
-- visuals failed with "Error fetching data". This version creates exactly one
-- row per CustomerName.
--
-- Re-run safety:
--   * the two dimension inserts use NOT EXISTS, so they never duplicate
--   * the fact insert does NOT check, so run each year only once
--     (to reload: TRUNCATE TABLE Sales.Fact_Sales first)
-- ============================================================

CREATE OR ALTER PROCEDURE Sales.LoadDataFromStagingLakehouse (@OrderYear INT)
AS
BEGIN
    -- 1. New customers only, one row per CustomerName (the key)
    INSERT INTO Sales.Dim_Customer (CustomerID, CustomerName, FirstName, LastName, EmailAddress)
    SELECT s.CustomerName, s.CustomerName,
           MIN(s.FirstName), MIN(s.LastName), MIN(s.EmailAddress)
    FROM Sales.Staging_SalesData s
    WHERE YEAR(s.OrderDate) = @OrderYear
      AND NOT EXISTS (SELECT 1
                      FROM Sales.Dim_Customer c
                      WHERE c.CustomerID = s.CustomerName)
    GROUP BY s.CustomerName;

    -- 2. New items only
    INSERT INTO Sales.Dim_Item (ItemID, ItemName)
    SELECT DISTINCT s.Item, s.Item
    FROM Sales.Staging_SalesData s
    WHERE YEAR(s.OrderDate) = @OrderYear
      AND NOT EXISTS (SELECT 1 FROM Sales.Dim_Item i WHERE i.ItemName = s.Item);

    -- 3. All sales lines for that year
    INSERT INTO Sales.Fact_Sales (CustomerID, ItemID, SalesOrderNumber, SalesOrderLineNumber,
                                  OrderDate, Quantity, TaxAmount, UnitPrice, [Year], [Month])
    SELECT s.CustomerName, s.Item, s.SalesOrderNumber, s.SalesOrderLineNumber,
           s.OrderDate, s.Quantity, s.TaxAmount, s.UnitPrice, s.[Year], s.[Month]
    FROM Sales.Staging_SalesData s
    WHERE YEAR(s.OrderDate) = @OrderYear;
END
GO
