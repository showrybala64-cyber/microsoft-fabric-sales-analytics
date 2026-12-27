# ============================================================
# Fabric notebook (PySpark): raw CSV in the Lakehouse -> Delta table
# Attach it to the Lakehouse DataStaging_LakeHouse.
# Paste each "Cell" block into its own notebook cell.
# ============================================================

# Cell 1: parameter cell (toggle "parameter cell" on, so a pipeline can override it)
table_name = "Sales_Data"

# Cell 2: imports
from pyspark.sql.functions import *

# Cell 3: read the raw file written by the pipeline's Copy data activity
df = spark.read.format("csv").option("header", "true").load("Files/SourceFilesSales/Sales_Data")

# Cell 4: add Year and Month columns taken from OrderDate
df = df.withColumn("Year", year(col("OrderDate")))
df = df.withColumn("Month", month(col("OrderDate")))

# Cell 5: save as a Delta table
# UPDATED: the tutorial uses mode("append"). Append adds every row again on each
# run, which doubled the data here. "overwrite" is safe to re-run.
df.write.format("delta").mode("overwrite").saveAsTable(table_name)
