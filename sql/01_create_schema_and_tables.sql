-- ============================================================
-- 01 - Schema and tables for the Warehouse (LT_Reporting_DWH)
-- Run in: Fabric Warehouse > New SQL query
-- Based on the schema script from the original tutorial repo,
-- with two extra columns on Dim_Item (ProductGroup, ProductModel)
-- and the Dim_Month / Dim_Metric tables added at the end.
-- ============================================================

CREATE SCHEMA [Sales]
GO

-- Fact table: one row per order line
IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'Fact_Sales' AND SCHEMA_NAME(schema_id) = 'Sales')
    CREATE TABLE Sales.Fact_Sales (
        CustomerID           VARCHAR(255) NOT NULL,
        ItemID               VARCHAR(255) NOT NULL,
        SalesOrderNumber     VARCHAR(30),
        SalesOrderLineNumber INT,
        OrderDate            DATE,
        Quantity             INT,
        TaxAmount            FLOAT,
        UnitPrice            FLOAT,
        [Year]               INT,
        [Month]              INT
    );
GO

-- Customer dimension
IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'Dim_Customer' AND SCHEMA_NAME(schema_id) = 'Sales')
    CREATE TABLE Sales.Dim_Customer (
        CustomerID   VARCHAR(255) NOT NULL,
        CustomerName VARCHAR(255) NOT NULL,
        FirstName    VARCHAR(255) NOT NULL,
        LastName     VARCHAR(255) NOT NULL,
        EmailAddress VARCHAR(255) NOT NULL
    );
GO
ALTER TABLE Sales.Dim_Customer
    ADD CONSTRAINT PK_Dim_Customer PRIMARY KEY NONCLUSTERED (CustomerID) NOT ENFORCED;
GO

-- Item dimension (ADDED: ProductGroup and ProductModel, filled by 05_dim_item_enrichment.sql)
IF NOT EXISTS (SELECT * FROM sys.tables WHERE name = 'Dim_Item' AND SCHEMA_NAME(schema_id) = 'Sales')
    CREATE TABLE Sales.Dim_Item (
        ItemID       VARCHAR(255) NOT NULL,
        ItemName     VARCHAR(255) NOT NULL,
        ProductGroup VARCHAR(30),
        ProductModel VARCHAR(60)
    );
GO
ALTER TABLE Sales.Dim_Item
    ADD CONSTRAINT PK_Dim_Item PRIMARY KEY NONCLUSTERED (ItemID) NOT ENFORCED;
GO

-- ADDED: month names. Direct Lake models cannot have calculated columns,
-- so the month names must come from a real table.
CREATE TABLE Sales.Dim_Month (
    MonthNumber INT,
    MonthName   VARCHAR(3)
);
INSERT INTO Sales.Dim_Month VALUES
    (1,'Jan'),(2,'Feb'),(3,'Mar'),(4,'Apr'),(5,'May'),(6,'Jun'),
    (7,'Jul'),(8,'Aug'),(9,'Sep'),(10,'Oct'),(11,'Nov'),(12,'Dec');
GO

-- ADDED: the list of metrics for the Category slicer (the dashboard metric switch).
-- Direct Lake models cannot have calculated tables, so this is a real table too.
CREATE TABLE Sales.Dim_Metric (
    MetricName  VARCHAR(20),
    MetricOrder INT
);
INSERT INTO Sales.Dim_Metric VALUES
    ('Revenue', 1),
    ('Orders', 2),
    ('Avg Unit Price', 3);
GO
