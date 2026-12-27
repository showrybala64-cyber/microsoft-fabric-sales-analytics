-- ============================================================
-- 04 - Load the data, one year at a time (run each line ONCE)
-- Expected rows added to Sales.Fact_Sales:
--   2019 = 1,201   2020 = 2,733   2021 = 28,784   total = 32,718
-- ============================================================

EXEC Sales.LoadDataFromStagingLakehouse 2019;
EXEC Sales.LoadDataFromStagingLakehouse 2020;
EXEC Sales.LoadDataFromStagingLakehouse 2021;
