# Untitled-1.py
import datetime
import pyodbc
from typing import List, Dict, Any

def query_sql_server(sqlquery: str ) -> List[Dict[str, Any]]:
    """
    Run a parameterized query on SQL Server using SQL
    Returns list of rows as dicts.
    The provided connection_string parameter is ignored; connection is built inside.
    """
    server = 'masked-server.example.local'
    database = 'tagnet'
    username = 'masked_user'
    password = '********'
 
    cnxn = pyodbc.connect(
            'DRIVER={ODBC Driver 17 for SQL Server};'
            f'SERVER={server};DATABASE={database};UID={username};PWD={password}',
            timeout=0,
            autocommit=True
        )
    
    sql = sqlquery
    cur = cnxn.cursor()
    cur.execute(sql)
        # Advance through any non-query result sets (e.g., DROP/CREATE/INSERT) until we find a SELECT
    while cur.description is None:
        if not cur.nextset():
            print('No result set with rows found')
            return []
    cols = [desc[0] for desc in cur.description] if cur.description else []
    results = cur.fetchall()
    return [dict(zip(cols, row)) for row in results]
    cur.close()
    cnxn.close()


# Example usage:
if __name__ == "__main__":
    conn_str = (
        "DRIVER={ODBC Driver 17 for SQL Server};"
        "SERVER=your_server;DATABASE=your_db;UID=your_user;PWD=your_password;"
    )
    start = "2026-01-01 00:00:00.000"
    end = "2026-01-03 23:59:59.999"
    rows = query_sql_server(start, end)
    for r in rows:
        print(r)