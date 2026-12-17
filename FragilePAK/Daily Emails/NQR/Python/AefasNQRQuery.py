"""
AefasNQRQuery.py - run a SQL Server query and return rows as dicts (macOS version)

Changes from the Windows version:
  * Picks whichever Microsoft ODBC driver is installed on the Mac
    ("ODBC Driver 17 for SQL Server" preferred, 18 also works).
  * The connection is now always closed (the Windows code returned before closing).
  * Running this file directly tests the connection:  .venv/bin/python AefasNQRQuery.py
"""
import os
import subprocess
import sys
from pathlib import Path
from typing import Any, Dict, List

import pyodbc

SERVER = os.environ.get("NQR_SQL_SERVER", "10.0.0.10")
DATABASE = os.environ.get("NQR_SQL_DATABASE", "tagnet")
USERNAME = os.environ.get("NQR_SQL_USER", "masked_user")
PASSWORD = os.environ.get("NQR_SQL_PASSWORD", "********")

PREFERRED_DRIVERS = ("ODBC Driver 17 for SQL Server", "ODBC Driver 18 for SQL Server")


def ensure_odbc_openssl(prefixes=("/opt/homebrew", "/usr/local")) -> None:
    """
    Microsoft ODBC Driver 17 only works with OpenSSL 1.1/3.x and loads it from
    <homebrew>/opt/openssl/lib. Homebrew points that link at OpenSSL 4, which gives
    "OpenSSL library could not be loaded". Point the link at openssl@3 (no-op when already right).
    """
    if sys.platform != "darwin" and prefixes == ("/opt/homebrew", "/usr/local"):
        return
    prefix = next((Path(p) for p in prefixes if (Path(p) / "opt/msodbcsql17").exists()), None)
    if prefix is None:
        return
    link = prefix / "opt/openssl"
    if (link / "lib/libssl.3.dylib").exists():
        return
    target = prefix / "opt/openssl@3"
    if not (target / "lib/libssl.3.dylib").exists():
        print("Installing openssl@3 for the SQL Server ODBC driver ...")
        subprocess.run([str(prefix / "bin/brew"), "install", "openssl@3"], check=False)
    if not (target / "lib/libssl.3.dylib").exists():
        print("WARNING: openssl@3 is missing - run setup_mac.command")
        return
    tmp = link.with_name("openssl.nqr-tmp")
    if tmp.is_symlink() or tmp.exists():
        tmp.unlink()
    tmp.symlink_to(target.resolve())
    os.replace(tmp, link)  # swap the link in one step
    print(f"Pointed {link} at OpenSSL 3 for the SQL Server ODBC driver")


_OPENSSL_CHECKED = False


def pick_driver() -> str:
    installed = pyodbc.drivers()
    for d in PREFERRED_DRIVERS:
        if d in installed:
            return d
    raise RuntimeError(
        "No Microsoft ODBC driver for SQL Server is installed (found: %s). "
        "Run setup_mac.sh in the Python folder." % (installed or "none")
    )


def get_connection():
    global _OPENSSL_CHECKED
    if not _OPENSSL_CHECKED:
        ensure_odbc_openssl()
        _OPENSSL_CHECKED = True
    driver = pick_driver()
    conn_str = (
        f"DRIVER={{{driver}}};SERVER={SERVER};DATABASE={DATABASE};UID={USERNAME};PWD={PASSWORD};"
        # Same behaviour as Driver 17 on Windows (Driver 18 would otherwise
        # insist on a trusted encryption certificate).
        "Encrypt=no;TrustServerCertificate=yes;"
    )
    return pyodbc.connect(conn_str, timeout=0, autocommit=True)


def query_sql_server(sqlquery: str) -> List[Dict[str, Any]]:
    """
    Run a SQL script on SQL Server and return the first result set as a list of dicts.
    Non-query statements before the SELECT (SET, DROP/CREATE, INSERT...) are skipped.
    """
    cnxn = get_connection()
    try:
        cur = cnxn.cursor()
        cur.execute(sqlquery)
        # Advance through any non-query result sets until we find a SELECT
        while cur.description is None:
            if not cur.nextset():
                print("No result set with rows found")
                return []
        cols = [desc[0] for desc in cur.description]
        results = cur.fetchall()
        cur.close()
        return [dict(zip(cols, row)) for row in results]
    finally:
        cnxn.close()


if __name__ == "__main__":
    print("ODBC drivers installed:", pyodbc.drivers())
    print("Using driver:", pick_driver())
    print(f"Connecting to {SERVER} / {DATABASE} ...")
    rows = query_sql_server("SELECT @@SERVERNAME AS server_name, GETDATE() AS server_time")
    print("Connected OK:", rows[0])
