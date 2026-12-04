
from pathlib import Path
import pandas as pd
import pyodbc

# SQL Server connection
conn_str = (
    "DRIVER={ODBC Driver 18 for SQL Server};"
    "SERVER=localhost;"
    "DATABASE=US_Housing_DW;"
    "Trusted_Connection=yes;"
    "Encrypt=yes;"
    "TrustServerCertificate=yes;"
)

# Notebook output file
csv_file = Path(
    r"D:\bi project\Machine Learning\Loader\Excel_Run\ML_Predictions.csv"
)
df = pd.read_csv(csv_file)
df["Baseline_HPI_SA"] = df["HPI_Origin"]
columns = [
    "StateCode",
    "OriginPeriod",
    "TargetPeriod",
    "HPI_Origin",
    "Actual_HPI_SA",
    "Pred_HPI_SA",
    "Baseline_HPI_SA",
    "RowType"
]

df = df[columns]
df = df.astype(object).where(pd.notna(df), None)

insert_sql = """
INSERT INTO dbo.MLPredictions (
    StateCode, OriginPeriod, TargetPeriod,
    HPI_Origin, Actual_HPI_SA, Pred_HPI_SA,
    Baseline_HPI_SA, RowType
)
VALUES (?, ?, ?, ?, ?, ?, ?, ?)
"""

with pyodbc.connect(conn_str) as conn:
    cursor = conn.cursor()

    cursor.execute("DELETE FROM dbo.MLPredictions")

    cursor.executemany(
        insert_sql,
        df.itertuples(index=False, name=None)
    )

    conn.commit()

print(f"Successfully loaded {len(df)} rows into dbo.MLPredictions")
print(df["RowType"].value_counts())
