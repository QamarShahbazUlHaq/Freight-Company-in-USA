import pyodbc
import pandas as pd
import os
from datetime import datetime

# -----------------------
# CONFIG
# -----------------------
source_conn_str = (
    "DRIVER={ODBC Driver 17 for SQL Server};"
    "SERVER=masked-server.example.local;"
    "DATABASE=tagnet;"
    "UID=masked_user;"
    "PWD=********"
)

dest_conn_str = (
    "DRIVER={ODBC Driver 17 for SQL Server};"
    "SERVER=masked-server.example.local;"
    "DATABASE=tagnet_reporting;"
    "UID=masked_user;"
    "PWD=********"
)

sql_folder = r"C:\Users\user\Documents\FragilePAK\NetworkSummaryDaily"
target_schema = "cache"

# -----------------------
# GET SQL FILES
# -----------------------
sql_files = [f for f in os.listdir(sql_folder) if f.endswith(".sql")]

# -----------------------
# EXECUTION
# -----------------------
def run_pipeline():
    print(f"Starting job at {datetime.now()}")

    source_conn = pyodbc.connect(source_conn_str)
    dest_conn = pyodbc.connect(dest_conn_str)

    for file in sql_files:
        file_path = os.path.join(sql_folder, file)

        print(f"Running: {file}")

        with open(file_path, 'r') as f:
            query = f.read()

        # Pull data from source
        df = pd.read_sql(query, source_conn)

        # Table name = file name without extension
        table_name = os.path.splitext(file)[0]

        print(f"Pushing to {target_schema}.{table_name}")

        cursor = dest_conn.cursor()

        # Drop table if exists
        cursor.execute(f"""
        IF OBJECT_ID('{target_schema}.{table_name}', 'U') IS NOT NULL
            DROP TABLE {target_schema}.{table_name}
        """)
        dest_conn.commit()

        # Create table dynamically
        cols = ", ".join([f"[{col}] NVARCHAR(MAX)" for col in df.columns])
        cursor.execute(f"CREATE TABLE {target_schema}.{table_name} ({cols})")
        dest_conn.commit()

        # Insert data
        cursor.fast_executemany = True

        placeholders = ",".join(["?"] * len(df.columns))

        data = [
            tuple(None if pd.isna(x) else str(x) for x in row)
            for row in df.values
        ]

        cursor.executemany(
            f"INSERT INTO {target_schema}.{table_name} VALUES ({placeholders})",
            data
        )

        dest_conn.commit()

    source_conn.close()
    dest_conn.close()

    print(f"Job finished at {datetime.now()}")


if __name__ == "__main__":
    run_pipeline()