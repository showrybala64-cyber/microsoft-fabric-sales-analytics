-- ============================================================
-- 05 - ADDED: group the 130 items for the dashboard
-- Run AFTER 04_run_load.sql (Dim_Item must already hold the items).
--
-- Item names look like "Road-250 Red, 44": model + color + frame size.
-- Ranking those variants one by one is noisy, so two roll-ups are added:
--   ProductGroup: 7 groups (Road Bikes, Mountain Bikes, Touring Bikes,
--                 Clothing, Tires and Tubes, Accessories, Helmets)
--   ProductModel: 40 models (Road-250, Mountain-200, Sport-100 Helmet, ...)
-- ============================================================

UPDATE Sales.Dim_Item SET ProductGroup = CASE
    WHEN ItemName LIKE '%Tire%'              THEN 'Tires and Tubes'
    WHEN ItemName LIKE 'Mountain-%'          THEN 'Mountain Bikes'
    WHEN ItemName LIKE 'Road-%'              THEN 'Road Bikes'
    WHEN ItemName LIKE 'Touring-%'           THEN 'Touring Bikes'
    WHEN ItemName LIKE 'Sport-100 Helmet%'   THEN 'Helmets'
    WHEN ItemName LIKE '%Jersey%' OR ItemName LIKE '%Vest%' OR ItemName LIKE '%Gloves%'
      OR ItemName LIKE '%Socks%'  OR ItemName LIKE '%Shorts%' OR ItemName LIKE '%Logo Cap%'
                                             THEN 'Clothing'
    ELSE 'Accessories' END;

UPDATE Sales.Dim_Item SET ProductModel = CASE
    -- bikes: the text before the first space ("Road-250 Red, 44" -> "Road-250")
    WHEN ProductGroup IN ('Mountain Bikes', 'Road Bikes', 'Touring Bikes')
        THEN LEFT(ItemName, CHARINDEX(' ', ItemName) - 1)
    -- clothing and helmets: the text before the comma ("Classic Vest, L" -> "Classic Vest")
    WHEN CHARINDEX(',', ItemName) > 0
        THEN LEFT(ItemName, CHARINDEX(',', ItemName) - 1)
    -- everything else keeps its full name
    ELSE ItemName END;

-- Check: 7 groups (28 / 38 / 22 / 20 / 10 / 9 / 3 items) and 40 models
SELECT ProductGroup, COUNT(*) AS items FROM Sales.Dim_Item GROUP BY ProductGroup;
SELECT ProductModel, COUNT(*) AS variants FROM Sales.Dim_Item GROUP BY ProductModel ORDER BY ProductModel;
