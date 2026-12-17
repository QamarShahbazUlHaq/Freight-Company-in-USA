import pyodbc
import pandas as pd

def load_fact_out_for_delivery():
    # Source connection parameters
    src_server = 'masked-server.example.local'
    src_db = 'tagnet'
    src_user = 'masked_cache_user'
    src_pwd = '********'
    #src_user = 'masked_user'
    #src_pwd = '********'

    # Target connection parameters
    tgt_server = 'masked-server.example.local'
    tgt_db = 'tagnet_reporting'
    tgt_user = 'masked_cache_user'
    tgt_pwd = '********'

    # Connect to source
    src_conn = pyodbc.connect(
        f"DRIVER={{ODBC Driver 17 for SQL Server}};SERVER={src_server};DATABASE={src_db};UID={src_user};PWD={src_pwd};Encrypt=no;TrustServerCertificate=yes"
    )
    # Hardcoded query
    query = "EXEC tagnet_AppointmentSPN_OutForDeliveryReportByDateAndSP 'ALL', '2025-06-12', '2025-06-13'"
    df = pd.read_sql(query, src_conn)
    src_conn.close()
    print (df)
    # Connect to target
    tgt_conn = pyodbc.connect(
        f"DRIVER={{ODBC Driver 17 for SQL Server}};SERVER={tgt_server};DATABASE={tgt_db};UID={tgt_user};PWD={tgt_pwd};Encrypt=no;TrustServerCertificate=yes"
    )
    cursor = tgt_conn.cursor()

    # Delete existing data
    cursor.execute("DELETE FROM tagnet_reporting.bronze.factOutForDelivery")
    tgt_conn.commit()

    # Insert data
    if not df.empty:
        placeholders = ','.join(['?'] * len(df.columns))
        insert_sql = (
            "INSERT INTO tagnet_reporting.bronze.factOutForDelivery "
            f"({','.join('['+c+']' for c in df.columns)}) VALUES ({placeholders})"
        )
        for row in df.itertuples(index=False, name=None):
            cursor.execute(insert_sql, row)
        tgt_conn.commit()

    cursor.close()
    tgt_conn.close()

# Run the function
load_fact_out_for_delivery()
