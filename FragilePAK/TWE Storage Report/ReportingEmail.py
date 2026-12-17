import os
import pyodbc
from typing import List, Dict, Any

from reportlab.platypus import SimpleDocTemplate, Table, TableStyle, Paragraph, Spacer, PageBreak
from reportlab.lib import colors
from reportlab.lib.pagesizes import A3, A4
from reportlab.lib.styles import ParagraphStyle


# ---------------------------
# SQL SERVER CONNECTION
# ---------------------------
def query_sql_server(sqlquery: str) -> List[Dict[str, Any]]:
    server = 'masked-server.example.local'
    database = 'tagnet'
    username = 'masked_user'
    password = '********'

    cnxn = pyodbc.connect(
        'DRIVER={ODBC Driver 17 for SQL Server};'
        f'SERVER={server};DATABASE={database};UID={username};PWD={password}',
        timeout=30,
        autocommit=True
    )

    cur = cnxn.cursor()

    try:
        cur.execute(sqlquery)

        results = []

        while True:
            if cur.description:
                cols = [c[0] for c in cur.description]
                rows = cur.fetchall()
                results = [dict(zip(cols, r)) for r in rows]

            if not cur.nextset():
                break

        return results

    except Exception as e:
        print("❌ SQL Error:", e)
        print(sqlquery[:300])
        return []

    finally:
        cur.close()
        cnxn.close()

 

# ---------------------------
# RUN
# ---------------------------
if __name__ == "__main__":

    import pandas as pd

    folder_path = r"C:\Users\user\Documents\FragilePAK\TWE Storage Report"

    os.makedirs(folder_path, exist_ok=True)

    excel_file = os.path.join(folder_path, "TWE_Report.xlsx")

    # ---------------------------------
    # SQL QUERIES
    # ---------------------------------
    queries = {
        
        "2022": """
            EXEC dbo.tagnet_SKUInvoiceVerificationDEC2021WECA099CA004Since07012019_SLICEDBYYEAR
            @sp = 'TX099',
            @year = '2022',
            @partnerId = 165
        """,

        "2023": """
            EXEC dbo.tagnet_SKUInvoiceVerificationDEC2021WECA099CA004Since07012019_SLICEDBYYEAR
            @sp = 'TX099',
            @year = '2023',
            @partnerId = 165
        """,

        "2024": """
            EXEC dbo.tagnet_SKUInvoiceVerificationDEC2021WECA099CA004Since07012019_SLICEDBYYEAR
            @sp = 'TX099',
            @year = '2024',
            @partnerId = 165
        """,

        "2025": """
            EXEC dbo.tagnet_SKUInvoiceVerificationDEC2021WECA099CA004Since07012019_SLICEDBYYEAR
            @sp = 'TX099',
            @year = '2025',
            @partnerId = 165
        """,

        "2026": """
            EXEC dbo.tagnet_SKUInvoiceVerificationDEC2021WECA099CA004Since07012019_SLICEDBYYEAR
            @sp = 'TX099',
            @year = '2026',
            @partnerId = 165
        """
    }

    # ---------------------------------
    # CREATE EXCEL
    # ---------------------------------
    print("Creating Excel File...")

    with pd.ExcelWriter(excel_file, engine="openpyxl") as writer:

        for year, sqlquery in queries.items():

            print(f"Running Query For Year: {year}")

            results = query_sql_server(sqlquery)

            if not results:
                print(f"No data returned for {year}")
                continue

            # ---------------------------------
            # DATAFRAME
            # ---------------------------------
            df = pd.DataFrame(results)

            # ---------------------------------
            # SAVE CSV
            # ---------------------------------
            csv_file = os.path.join(
                folder_path,
                f"TWE_Report_{year}.csv"
            )

            df.to_csv(
                csv_file,
                index=False,
                encoding="utf-8-sig"
            )

            print(f"CSV Saved: {csv_file}")

            # ---------------------------------
            # WRITE TO EXCEL SHEET
            # ---------------------------------
            sheet_name = str(year)[:31]

            df.to_excel(
                writer,
                sheet_name=sheet_name,
                index=False
            )

            worksheet = writer.sheets[sheet_name]

            # ---------------------------------
            # AUTO COLUMN WIDTH
            # ---------------------------------
            for column_cells in worksheet.columns:

                max_length = 0
                column_letter = column_cells[0].column_letter

                for cell in column_cells:

                    try:
                        cell_length = len(str(cell.value))

                        if cell_length > max_length:
                            max_length = cell_length

                    except:
                        pass

                worksheet.column_dimensions[column_letter].width = min(max_length + 2, 60)

    print(f"Excel Created: {excel_file}")

    print("Process Completed.")