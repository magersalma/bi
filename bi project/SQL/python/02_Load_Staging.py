from pathlib import Path
import pandas as pd
import pyodbc
import os

server = os.environ.get("BI_SQL_SERVER", "localhost")
conn = (f"DRIVER={{ODBC Driver 18 for SQL Server}};SERVER={server};"
        "DATABASE=US_Housing_DW;Trusted_Connection=yes;"
        "Encrypt=yes;TrustServerCertificate=yes;")
file = Path(__file__).resolve().parent.parent / "data" / "Unmodeled_Dataset_2002_2016(1).xlsx"
mapping = {"stg_HPI_PO_State": "stg.HPI_PO_State",
           "stg_Mortgage_Performance": "stg.Mortgage_Performance",
           "stg_Mortgage_Rates": "stg.Mortgage_Rates"}

with pyodbc.connect(conn) as db:
    cursor = db.cursor()
    for sheet, table in mapping.items():
        data = pd.read_excel(file, sheet_name=sheet)
        data = data.astype(object).where(data.notna(), None)
        cols = ",".join(f"[{x}]" for x in data.columns)
        params = ",".join("?" for _ in data.columns)
        cursor.execute(f"TRUNCATE TABLE {table}")
        cursor.executemany(f"INSERT INTO {table} ({cols}) VALUES ({params})",
                           data.itertuples(index=False, name=None))
        db.commit()
        print(f"LOADED {table}: {len(data):,} rows")
