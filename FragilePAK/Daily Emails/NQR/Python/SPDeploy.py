#!/usr/bin/env python3
"""
Run every .sql file in a folder (and its subfolders) against SQL Server.
Each file is sent exactly as it is, as one batch. Nothing in the file is changed.

Setup (once):
    pip install pyodbc
    brew tap microsoft/mssql-release https://github.com/Microsoft/homebrew-mssql-release
    brew install msodbcsql18

Run:
    python3 deploy_sql_scripts.py
"""

import getpass
from pathlib import Path

import pyodbc

FOLDER   = Path.home() / "Downloads" / "FCP_ScoreCard_Summary_TOTAL"
SERVER   = "masked-server.example.local"
DATABASE = "tagnet"
DRIVER   = "ODBC Driver 18 for SQL Server"

user     = "masked_user"
password = "********"

conn_str = (f"DRIVER={{{DRIVER}}};SERVER={SERVER};DATABASE={DATABASE};"
            f"UID={user};PWD={{{password.replace('}', '}}')}}};"
            "Encrypt=yes;TrustServerCertificate=yes;")

conn = pyodbc.connect(conn_str, autocommit=True)
cur = conn.cursor()

# Files with RUN_FIRST in the name go first, then the rest in folder/file order
files = sorted(FOLDER.rglob("*.sql"), key=lambda p: ("RUN_FIRST" not in p.name, str(p).lower()))

ok, failed = 0, []
for f in files:
    sql = f.read_text(encoding="utf-8-sig")
    try:
        cur.execute(sql)
        while cur.nextset():
            pass
        ok += 1
        print(f"OK      {f.relative_to(FOLDER)}")
    except pyodbc.Error as e:
        failed.append(f)
        print(f"FAILED  {f.relative_to(FOLDER)}\n        {e}")

conn.close()
print(f"\n{ok} succeeded, {len(failed)} failed, {len(files)} files")