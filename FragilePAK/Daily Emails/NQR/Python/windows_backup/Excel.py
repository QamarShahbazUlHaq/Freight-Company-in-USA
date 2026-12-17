from pathlib import Path
from typing import List, Dict, Any
import os
import shutil
import stat
from copy import copy
from datetime import datetime
from openpyxl import load_workbook
from openpyxl.utils import get_column_letter
from openpyxl.utils.cell import column_index_from_string
import re
import time
from openpyxl.formula.translate import Translator
import win32com.client as win32
import AefasNQRQuery
import NQROrders
from datetime import timedelta
# Excel.py
# GitHub Copilot
# Requires: openpyxl
# pip install openpyxl
def copy_last_column_to_next(path, sheet_name="Historical Weekly Data", make_backup=False):

    path = os.path.abspath(path)
    app = xw.App(visible=False)
    app.display_alerts = False
    app.screen_updating = False

    try:
        if make_backup:
            backup_path = path.replace(".xlsx", "_backup.xlsx")
            shutil.copy2(path, backup_path)

        wb = app.books.open(path)
        ws = wb.sheets[sheet_name]

        # Find last used column in row 1
        last_col = ws.range(1, ws.cells.last_cell.column).end("left").column

        src_col = last_col
        dest_col = last_col + 1

        # Find last used row in source column
        last_row = ws.range(ws.cells.last_cell.row, src_col).end("up").row

        src_range = ws.range((1, src_col), (last_row, src_col))
        dst_range = ws.range((1, dest_col), (last_row, dest_col))

        # Copy values + formulas + formats safely
        src_range.api.Copy(dst_range.api)

        wb.save()
        wb.close()

    finally:
        app.quit()


def replace_second_last_column_with_values_excel(
    path,
    sheet_name="Historical Weekly Data",
    make_backup=False
):
    if make_backup:
        shutil.copy2(path, path.replace(".xlsx", "_backup.xlsx"))

    excel = win32.Dispatch("Excel.Application")
    excel.Visible = False
    excel.DisplayAlerts = False

    wb = excel.Workbooks.Open(os.path.abspath(path))
    excel.CalculateFull()  # force recalculation

    ws = wb.Worksheets(sheet_name)

    # last populated column (row 1)
    last_col = ws.Cells(1, ws.Columns.Count).End(-4159).Column  # xlToLeft
    target_col = last_col - 1
    if target_col < 1:
        raise ValueError("Not enough populated columns")

    # last populated row in that column
    last_row = ws.Cells(ws.Rows.Count, target_col).End(-4162).Row  # xlUp

    rng = ws.Range(
        ws.Cells(1, target_col),
        ws.Cells(last_row, target_col)
    )

    # 🔥 THIS is the key line
    rng.Value = rng.Value

    wb.Save()
    wb.Close()

def delete_rows_from_3_to_end(path, sheet_name, make_backup=False):
    if make_backup:
        shutil.copy2(path, path.replace(".xlsx", "_backup.xlsx"))

    wb = load_workbook(path)
    ws = wb[sheet_name]

    last_row = ws.max_row
    if last_row >= 3:
        ws.delete_rows(idx=3, amount=last_row - 2)

    wb.save(path)



def populate_sheet_from_dicts(
    data: List[Dict[str, Any]],
    path: str,
    sheet_name: str,
    start_row: int = 3,
    make_backup: bool = False,
    partner: str=''
):
    if make_backup:
        shutil.copy2(path, path.replace(".xlsx", "_backup.xlsx"))

    if not data:
        return
    time_columns = {"TimeWindow Start", "TimeWindow End","Delivery Actual Arrive Time","Delivery Actual Depart Time"}
    time_format = "h:mm:ss AM/PM"  # Excel format
    wb = load_workbook(path)
    ws = wb[sheet_name]

    columns = list(data[0].keys())
    row_idx = start_row

    for record in data:
        for col_idx, key in enumerate(columns, start=1):
            value = record.get(key)
             
            # 1️⃣ Handle NULL
            if value in (None, "", "NULL"):
                value = "NULL"
            elif isinstance(value, str):
                val = value.strip()
                # 2️⃣ Boolean conversion
                if val.upper() == "FALSE":
                    value = False
                elif val.upper() == "TRUE":
                    value = True
                else:
                    # 3️⃣ Try numeric conversion safely
                    no_comma = val.replace(",", "")
                    try:
                        # Try integer first
                        if "." not in no_comma:
                            value = int(no_comma)
                        else:
                            value = float(no_comma)
                    except ValueError:
                        # Not numeric → keep original string
                        value = val
            if key in time_columns and isinstance(value, datetime):
                ws.cell.number_format = "h:mm:ss AM/PM"
            ws.cell(row=row_idx, column=col_idx, value=value)
            if key in time_columns and isinstance(value, datetime):
                ws.cell.number_format = "h:mm:ss AM/PM"
        row_idx += 1
    #before saving let's copy formulas
    start_col='1'
    if sheet_name=='Delivered and Approved':
        if partner=='AAFES' :
            start_col='BR'
            end_col='CG'
        if partner=='Abbyson' :
            start_col='BX'
            end_col='CN'
        if partner=='Article' :
            start_col='CB'
            end_col='CS'
        if partner=='BTX' :
            start_col='CA'
            end_col='CR'    
        if partner=='Crate' :
            start_col='CB'
            end_col='CO'  
        if partner=='Cornerstone' :
            start_col='BS'
            end_col='CM'
        if partner=='Rocket' :
            start_col='BS'
            end_col='CM'  
        if partner=='Design' :
            start_col='BZ'
            end_col='CQ' 
        if partner=='Eshipping' :
            start_col='CA'
            end_col='CR'   
        if partner=='FragilePAK' :
            start_col='CA'
            end_col='CR'   
        if partner=='Harbor' :
            start_col='CA'
            end_col='CS' 
        if partner=='FragilePakDM' :
            start_col='CJ'
            end_col='CZ'   
        if partner=='Life' :
            start_col='CA'
            end_col='CR'   
        if partner=='LoveSac' :
            start_col='CA'
            end_col='CR'  
        if partner=='InExpress' :
            start_col='CB'
            end_col='CS'  
        if partner=='Surya' :
            start_col='BZ'
            end_col='CQ'   
        if partner=='TempurSealy' :
            start_col='CB'
            end_col='Cs'   
    if sheet_name=='Orders':
        if partner in ( 'Abbyson','BTX','Cornerstone','Rocket','Eshipping','FragilePAK','FragilePakDM','Harbor','Life','LoveSac','TempurSealy') :
            start_col='M'
            end_col='M'
        if partner in ('Article','Design','Surya','InExpress') :
            start_col='N'
            end_col='N'
    start_data_row=3
    formula_row=2
    if start_col != '1':
        start_col_idx = column_index_from_string(start_col)
        end_col_idx = column_index_from_string(end_col)

        # Find last populated row (based on column A)
        last_row = ws.max_row
        while last_row > start_data_row and ws.cell(row=last_row, column=1).value is None:
            last_row -= 1

        for col in range(start_col_idx, end_col_idx + 1):
            src_cell = ws.cell(row=formula_row, column=col)

            if not isinstance(src_cell.value, str) or not src_cell.value.startswith("="):
                continue  # skip non-formula cells

            for row in range(start_data_row, last_row + 1):
                dest_cell = ws.cell(row=row, column=col)
                dest_cell.value = Translator(
                    src_cell.value,
                    origin=src_cell.coordinate
                ).translate_formula(dest_cell.coordinate)

                dest_cell.number_format = src_cell.number_format

    wb.save(path)

import os
from typing import List, Dict, Any
def read_sql_file_safe(path: str) -> str:
    """
    Reads SQL file using multiple encodings to avoid decode errors.
    """
    encodings_to_try = [
        "utf-8",
        "utf-8-sig",
        "cp1252",     # very common from Windows / SSMS
        "latin-1"     # last-resort fallback (never fails)
    ]

    for enc in encodings_to_try:
        try:
            with open(path, "r", encoding=enc) as f:
                return f.read()
        except UnicodeDecodeError:
            continue

    # absolute fallback
    with open(path, "r", encoding="latin-1", errors="replace") as f:
        return f.read()
    
def Populate_excels_with_new_data(target_folder: str, sql_folder: str):
    excel_files = [f for f in os.listdir(target_folder) if f.lower().endswith(".xlsx")]

    for excel_file in excel_files:
        try:
            # --- derive key name from first word ---
            prefix = excel_file.split()[0]

            nqr_sql_path = os.path.join(sql_folder, f"{prefix}_NQR.sql")
            orders_sql_path = os.path.join(sql_folder, f"{prefix}_Orders.sql")
            excel_path = os.path.join(target_folder, excel_file)

            print(f"Processing: {excel_file}")

            # ---------- NQR ----------
            if os.path.exists(nqr_sql_path):
                sqlquery = read_sql_file_safe(nqr_sql_path)
                rows = AefasNQRQuery.query_sql_server(sqlquery)

                populate_sheet_from_dicts(
                    rows,
                    excel_path,
                    'Delivered and Approved',
                    start_row=2,
                    make_backup=False,
                    partner=prefix
                )
            else:
                print(f"Missing NQR SQL for {prefix}")

            # ---------- ORDERS ----------
            if os.path.exists(orders_sql_path):
                sqlquery = read_sql_file_safe(orders_sql_path)
                rows = AefasNQRQuery.query_sql_server(sqlquery)

                populate_sheet_from_dicts(
                    rows,
                    excel_path,
                    'Orders',
                    start_row=2,
                    make_backup=False,
                    partner=prefix
                )
            else:
                print(f"Missing Orders SQL for {prefix}")

        except Exception as e:
            print(f"Error processing {excel_file}: {e}")

import os
import xlwings as xw

def finalize_excels(source_folder: str, final_folder: str):
    os.makedirs(final_folder, exist_ok=True)

    app = xw.App(visible=False, add_book=False)
    app.display_alerts = False
    app.screen_updating = False

    try:
        for file in os.listdir(source_folder):
            if not file.lower().endswith(".xlsx"):
                continue

            src_path = os.path.join(source_folder, file)
            #new_name = file.replace("Formulas", "Final")
            #dest_path = os.path.join(final_folder, new_name)
            new_name = file.replace("Formulas", "Final").replace(".xlsx", ".xlsb")
            dest_path = os.path.join(final_folder, new_name)
            print(f"Finalizing: {file}")

            wb = app.books.open(src_path)

            try:
                for ws in wb.sheets:
                    # ✅ skip sheets that contain pivot tables
 #                   print(f"**********************************Checking sheet: {ws.name}")
                    try:
                        if ws.api.PivotTables().Count > 0:
                            print(f"Skipping pivot sheet: {ws.name}")
                            continue
                    except Exception:
                        pass

                    used = ws.used_range
                    if used is None:
                        continue

                    # ✅ TRUE Excel paste values (safe for formulas)
                    used.api.Copy()
                    used.api.PasteSpecial(Paste=-4163)  # xlPasteValues
                    app.api.CutCopyMode = False
#                   print(f"********************************** Finalized sheet: {ws.name}")

                # ✅ delete Orders sheet
                try:
                    wb.sheets["Orders"].delete()
                except Exception:
                    pass

                #wb.save(dest_path)
                wb.api.SaveAs(dest_path, FileFormat=50)  # 50 = xlExcel12 (.xlsx)

            finally:
                wb.close()

    finally:
        app.quit()
def prepare_excels(Source_folder):
    for file_name in os.listdir(Source_folder):
        if file_name.lower().endswith((".xlsx", ".xls")):
            source_path = os.path.join(Source_folder, file_name)
            print(f"Processing File : {source_path}")
            folder_match = re.search(r'\\(\d{8})\\', source_path)
            range_match = re.search(r'(\d{2}-\d{2}-\d{2})\s+to\s+(\d{2}-\d{2}-\d{2})', source_path)
            if not folder_match or not range_match:
                raise ValueError("source_path format unexpected")

            folder_date = datetime.strptime(folder_match.group(1), "%Y%m%d")
            d1 = datetime.strptime(range_match.group(1), "%m-%d-%y")
            d2 = datetime.strptime(range_match.group(2), "%m-%d-%y")

            folder_new = (folder_date + timedelta(days=7)).strftime("%Y%m%d")
            d1_new = (d1 + timedelta(days=7)).strftime("%m-%d-%y")
            d2_new = (d2 + timedelta(days=7)).strftime("%m-%d-%y")
            start_dt = datetime.strptime(d1_new, "%m-%d-%y")
            end_dt = datetime.strptime(d2_new, "%m-%d-%y")
            NQR_start = start_dt.strftime("%Y-%m-%d 00:00:00.000")
            NQR_end = end_dt.strftime("%Y-%m-%d 23:59:59.999")
            #print(d1_new, d2_new)
            target_path = source_path.replace("\\" + folder_match.group(1) + "\\", "\\" + folder_new + "\\")
            target_path = re.sub(r'\d{2}-\d{2}-\d{2}\s+to\s+\d{2}-\d{2}-\d{2}', f"{d1_new} to {d2_new}", target_path)
            target_folder=target_path
            os.makedirs(os.path.dirname(target_path), exist_ok=True)
            # force replace if destination exists
            if os.path.exists(target_path):
                try:
                    os.chmod(target_path, stat.S_IWRITE)
                except Exception:
                    pass
                os.remove(target_path)
            shutil.copy2(source_path, target_path)
            start = time.perf_counter()
            copy_last_column_to_next(target_path)
            elapsed = time.perf_counter() - start
            print(f"    copy_last_column_to_next took {elapsed:.3f} seconds")
            start = time.perf_counter()
            replace_second_last_column_with_values_excel(target_path)
            elapsed = time.perf_counter() - start
            print(f"    replace_second_last_column_with_values took {elapsed:.3f} seconds")
            start = time.perf_counter()
            delete_rows_from_3_to_end(target_path,'Delivered and Approved')
            elapsed = time.perf_counter() - start
            print(f"    delete_rows_from_3_to_end Delivered and approved took {elapsed:.3f} seconds")
            start = time.perf_counter()
            delete_rows_from_3_to_end(target_path,'Orders')
            elapsed = time.perf_counter() - start
            print(f"    delete_rows_from_3_to_end Orders took {elapsed:.3f} seconds")
    target_folder=rf"C:\Users\user\Documents\FragilePAK\Daily Emails\NQR\{newdate}\formulas"
def convert_xlsx_to_xlsb(input_folder):
    input_folder = Path(input_folder)
    output_folder = input_folder.parent / f"{input_folder.name}_xlsb"
    output_folder.mkdir(parents=True, exist_ok=True)

    excel = win32.Dispatch("Excel.Application")
    excel.Visible = False
    excel.DisplayAlerts = False

    try:
        for file in input_folder.glob("*.xlsx"):
            try:
                wb = excel.Workbooks.Open(str(file))

                output_file = output_folder / (file.stem + ".xlsb")

                # 50 = xlExcel12 (XLSB format)
                wb.SaveAs(str(output_file), FileFormat=50)
                wb.Close(False)

                print(f"Converted: {file.name} -> {output_file.name}")

            except Exception as e:
                print(f"Failed: {file.name} | {e}")

    finally:
        excel.Quit()

if __name__ == "__main__":
    # quick example - update path to your file when running directly
    date_folder = (datetime.now() - timedelta(days=7)).strftime("%Y%m%d")
    Source_folder = rf"C:\Users\user\Documents\FragilePAK\Daily Emails\NQR\{date_folder}\formulas"
    newdate=(datetime.now() - timedelta(days=0)).strftime("%Y%m%d")
    target_folder=rf"C:\Users\user\Documents\FragilePAK\Daily Emails\NQR\{newdate}\formulas"
    sql_folder= rf"C:\Users\user\Documents\FragilePAK\Daily Emails\NQR\sql"
    final_folder  = rf"C:\Users\user\Documents\FragilePAK\Daily Emails\NQR\{newdate}\final"
    target_folder=rf"C:\Users\user\Documents\FragilePAK\Daily Emails\NQR\{newdate}\formulas"
    #prepare_excels(Source_folder)
    Populate_excels_with_new_data(target_folder, sql_folder)
    finalize_excels(target_folder, final_folder)    
    convert_xlsx_to_xlsb(target_folder)   
