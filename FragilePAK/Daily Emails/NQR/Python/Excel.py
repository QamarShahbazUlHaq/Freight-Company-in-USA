"""
Excel.py - weekly NQR workbook refresh (macOS version)

Converted from the Windows version (backup in windows_backup/Excel.py):
  * win32com (Windows only) replaced with xlwings, which drives Excel for Mac.
  * Windows-only xlwings ".api" (COM) calls replaced with xlwings' own
    cross-platform methods (Range.copy / Range.paste / Book.save).
  * Hard-coded C:\\Users\\user\\... paths replaced with paths relative to this
    script: the NQR folder is the parent of the Python folder.
  * prepare_excels no longer depends on backslashes in paths.
  * Pivot-table sheets are detected by reading the .xlsx file itself
    (Excel for Mac has no PivotTables() call through xlwings).
  * One Excel session is shared by all files; if Excel is already open on the
    Mac it is reused and left open (only an Excel we started is quit).

Usage (from the Python folder, after running setup_mac.sh once):
    python Excel.py                      # this week's Monday from last week's Monday: prepare,
                                         # populate (SQL as of that Monday), finalize, xlsb.
                                         # e.g. run on Thu 29 Oct -> source 20261019, report 20261026
                                         # (an existing 20261026 is overwritten)
    python Excel.py --only AAFES         # one workbook only
    python Excel.py --date 20261102      # build the week of Monday 2 Nov instead
    python Excel.py --steps populate,finalize,xlsb   # re-populate without copying from last week
    (any Python works: the script switches to NQR/Python/.venv by itself)

Requires: openpyxl, xlwings, pyodbc (see requirements.txt)
"""
import os
import sys
from pathlib import Path as _Path

# --- Always run with this project's Python environment (NQR/Python/.venv) -----------------
# If started from another Python (e.g. VS Code's default interpreter), restart with the
# .venv one, which has openpyxl / xlwings / pyodbc installed.
_VENV_PY = _Path(__file__).resolve().parent / ".venv" / "bin" / "python"
if (_VENV_PY.exists() and _Path(sys.prefix).resolve() != _VENV_PY.parent.parent.resolve()
        and not os.environ.get("NQR_NO_REEXEC")):
    print(f"(switching to the NQR Python environment: {_VENV_PY})", flush=True)
    os.environ["NQR_NO_REEXEC"] = "1"
    os.execv(str(_VENV_PY), [str(_VENV_PY), "-u", str(_Path(__file__).resolve()), *sys.argv[1:]])

import argparse
import re
import shutil
import stat
import sys
import time
import xml.etree.ElementTree as ET
import zipfile
from contextlib import contextmanager
from datetime import date, datetime, timedelta
from pathlib import Path, PurePosixPath
from typing import Any, Dict, List, Optional

from openpyxl import load_workbook
from openpyxl.formula.translate import Translator
from openpyxl.utils.cell import column_index_from_string

import AefasNQRQuery

SCRIPT_DIR = Path(__file__).resolve().parent
DEFAULT_BASE_DIR = SCRIPT_DIR.parent  # .../Daily Emails/NQR


# --------------------------------------------------------------------------
# Helpers
# --------------------------------------------------------------------------
def _backup(path):
    path = str(path)
    root, ext = os.path.splitext(path)
    shutil.copy2(path, f"{root}_backup{ext}")


def _is_workbook(name: str, exts=(".xlsx",)) -> bool:
    """Real workbooks only: skip Excel lock files (~$...) and macOS '._' files."""
    return name.lower().endswith(exts) and not name.startswith(("~$", "."))


def _wanted(name: str, only: Optional[str]) -> bool:
    return not only or name.lower().startswith(only.lower())


@contextmanager
def excel_app(app=None):
    """
    Yield an xlwings App.  If `app` is given it is reused as-is.
    On a Mac there is only ever one Excel: if it is already running we use it
    and leave it running (so your own open workbooks are never closed);
    otherwise we start it hidden and quit it at the end.
    """
    if app is not None:
        yield app
        return

    import xlwings as xw

    owns_app = True
    if sys.platform == "darwin" and xw.apps.count > 0:
        app = xw.apps.active
        owns_app = False
    else:
        app = xw.App(visible=False, add_book=False)

    old_alerts, old_updating = app.display_alerts, app.screen_updating
    app.display_alerts = False
    app.screen_updating = False
    try:
        yield app
    finally:
        if owns_app:
            try:
                app.quit()
            except Exception:
                pass
        else:
            try:
                app.display_alerts = old_alerts
                app.screen_updating = old_updating
            except Exception:
                pass


def _paste_values(rng, attempts: int = 2):
    """Excel 'Paste Special > Values' on a range, in place (same as the Windows code)."""
    try:
        for attempt in range(1, attempts + 1):
            try:
                rng.copy()
                rng.paste(paste="values")
                return
            except Exception:
                if attempt < attempts:
                    time.sleep(3)  # Excel was busy (e.g. "Apple event timed out"): give it a moment
        # Excel still didn't answer: write the calculated values back instead (same result)
        print(f"    note: Excel was slow on {rng.sheet.name}!{rng.address}; froze it by writing the values "
              f"directly instead (same result)")
        rng.options(ndim=2).value = rng.options(ndim=2).value
    finally:
        try:
            rng.sheet.book.app.cut_copy_mode = False
        except Exception:
            pass


_STAGING_WARNED = False


def _staging_dir() -> Optional[Path]:
    """
    Excel for Mac is sandboxed: it shows a 'Grant File Access' prompt for every new file
    it opens outside its own folder. Files inside its container never prompt, so on a Mac
    Excel works on copies there and the results are moved back into the NQR folders.
    """
    if sys.platform != "darwin":
        return None
    d = Path.home() / "Library/Containers/com.microsoft.Excel/Data/NQR_staging"
    try:
        d.mkdir(parents=True, exist_ok=True)
        probe = d / ".write_test"
        probe.write_text("ok")
        probe.unlink()
    except OSError:
        global _STAGING_WARNED
        if not _STAGING_WARNED:
            print("NOTE: no access to Excel's private folder, so Excel will ask 'Grant File Access' "
                  "for new files.\n      Fix once: System Settings > Privacy & Security > Full Disk Access > "
                  "turn on the app you run this from (Terminal or Visual Studio Code), then restart it.")
            _STAGING_WARNED = True
        return None
    return d


@contextmanager
def staged_copy(path):
    """Yield a copy of `path` that Excel can open without prompts (the file itself off a Mac)."""
    path = Path(path)
    d = _staging_dir()
    if d is None:
        yield path
        return
    staged = d / path.name
    shutil.copy2(path, staged)
    try:
        yield staged
    finally:
        try:
            staged.unlink()
        except FileNotFoundError:
            pass


def _save_book_to(wb, work: Path, dest: Path):
    """Save an open workbook as `dest` (a new file), going through the staging folder on a Mac."""
    out = work.parent / dest.name if work.parent != dest.parent else dest
    if out.exists():
        out.unlink()
    wb.save(str(out))
    return out


def _move_into_place(out: Path, dest: Path):
    if out != dest:
        if dest.exists():
            dest.unlink()
        shutil.move(str(out), str(dest))


def sheets_with_pivot_tables(xlsx_path) -> set:
    """Names of the sheets in an .xlsx that contain a pivot table."""
    ns_main = "{http://schemas.openxmlformats.org/spreadsheetml/2006/main}"
    ns_rel = "{http://schemas.openxmlformats.org/officeDocument/2006/relationships}"
    ns_pkg = "{http://schemas.openxmlformats.org/package/2006/relationships}"
    found = set()
    try:
        with zipfile.ZipFile(xlsx_path) as z:
            names = set(z.namelist())
            rels = ET.fromstring(z.read("xl/_rels/workbook.xml.rels"))
            targets = {r.get("Id"): r.get("Target") for r in rels.iter(f"{ns_pkg}Relationship")}
            wb = ET.fromstring(z.read("xl/workbook.xml"))
            for sh in wb.iter(f"{ns_main}sheet"):
                target = targets.get(sh.get(f"{ns_rel}id"), "")
                target = target.lstrip("/")
                if not target.startswith("xl/"):
                    target = "xl/" + target
                p = PurePosixPath(target)
                sheet_rels = str(p.parent / "_rels" / (p.name + ".rels"))
                if sheet_rels in names and b"relationships/pivotTable" in z.read(sheet_rels):
                    found.add(sh.get("name"))
    except Exception as e:
        print(f"    could not check pivot tables in {Path(xlsx_path).name}: {e}")
    return found


# --------------------------------------------------------------------------
# Excel (xlwings) steps
# --------------------------------------------------------------------------
def _last_col_row1(ws):
    return ws.range((1, ws.cells.last_cell.column)).end("left").column  # (row, col) tuple: required on Mac


def _last_row_in_col(ws, col):
    return ws.range((ws.cells.last_cell.row, col)).end("up").row


def copy_last_column_to_next(path, sheet_name="Historical Weekly Data", make_backup=False, app=None):
    path = os.path.abspath(path)
    if make_backup:
        _backup(path)

    with excel_app(app) as xl, staged_copy(path) as work:
        wb = xl.books.open(str(work))
        try:
            ws = wb.sheets[sheet_name]
            src_col = _last_col_row1(ws)
            dest_col = src_col + 1
            last_row = _last_row_in_col(ws, src_col)

            src_range = ws.range((1, src_col), (last_row, src_col))
            dst_range = ws.range((1, dest_col), (last_row, dest_col))
            # Copy values + formulas + formats
            src_range.copy(dst_range)
            wb.save()
        finally:
            wb.close()
        if work != Path(path):
            shutil.copy2(work, path)  # bring Excel's result back


def replace_second_last_column_with_values_excel(
    path, sheet_name="Historical Weekly Data", make_backup=False, app=None
):
    path = os.path.abspath(path)
    if make_backup:
        _backup(path)

    with excel_app(app) as xl, staged_copy(path) as work:
        wb = xl.books.open(str(work))
        try:
            xl.calculate()  # force recalculation
            ws = wb.sheets[sheet_name]

            last_col = _last_col_row1(ws)
            target_col = last_col - 1
            if target_col < 1:
                raise ValueError("Not enough populated columns")
            last_row = _last_row_in_col(ws, target_col)

            rng = ws.range((1, target_col), (last_row, target_col))
            _paste_values(rng)  # formulas -> values
            wb.save()
        finally:
            wb.close()
        if work != Path(path):
            shutil.copy2(work, path)  # bring Excel's result back


def finalize_excels(source_folder, final_folder, only: Optional[str] = None, app=None):
    source_folder, final_folder = Path(source_folder), Path(final_folder)
    final_folder.mkdir(parents=True, exist_ok=True)

    with excel_app(app) as xl:
        for src_path in sorted(source_folder.iterdir()):
            if not _is_workbook(src_path.name) or not _wanted(src_path.name, only):
                continue
            new_name = src_path.name.replace("Formulas", "Final")
            dest_path = final_folder / (Path(new_name).stem + ".xlsb")
            print(f"Finalizing Excel file: {src_path.name}")

            pivot_sheets = sheets_with_pivot_tables(src_path)
            with staged_copy(src_path) as work:
                _finalize_one(xl, work, dest_path, pivot_sheets)


def _finalize_one(xl, work: Path, dest_path: Path, pivot_sheets: set):
    wb = xl.books.open(str(work))
    try:
        for ws in wb.sheets:
            # skip sheets that contain pivot tables
            if ws.name in pivot_sheets:
                print(f"Skipping pivot sheet: {ws.name}")
                continue
            used = ws.used_range
            if used is None:
                continue
            _paste_values(used)  # TRUE Excel paste values

        # delete Orders sheet
        try:
            wb.sheets["Orders"].delete()
        except Exception:
            pass

        out = _save_book_to(wb, work, dest_path)  # .xlsb extension -> Excel binary workbook
    finally:
        wb.close()
    _move_into_place(out, dest_path)


def convert_xlsx_to_xlsb(input_folder, only: Optional[str] = None, app=None):
    input_folder = Path(input_folder)
    output_folder = input_folder.parent / f"{input_folder.name}_xlsb"
    output_folder.mkdir(parents=True, exist_ok=True)

    with excel_app(app) as xl:
        for file in sorted(input_folder.glob("*.xlsx")):
            if not _is_workbook(file.name) or not _wanted(file.name, only):
                continue
            try:
                output_file = output_folder / (file.stem + ".xlsb")
                with staged_copy(file) as work:
                    wb = xl.books.open(str(work))
                    try:
                        out = _save_book_to(wb, work, output_file)
                    finally:
                        wb.close()
                    _move_into_place(out, output_file)
                print(f"Converting to xlsB: {file.name} -> {output_file.name}")
            except Exception as e:
                print(f"Failed: {file.name} | {e}")


# --------------------------------------------------------------------------
# openpyxl steps
# --------------------------------------------------------------------------
def delete_rows_from_3_to_end(path, sheet_name, make_backup=False):
    if make_backup:
        _backup(path)

    wb = load_workbook(path)
    ws = wb[sheet_name]

    last_row = ws.max_row
    if last_row >= 3:
        ws.delete_rows(idx=3, amount=last_row - 2)

    wb.save(path)


CALENDAR_UNTIL = date(2028, 12, 31)


def extend_calendar(path, until: date = CALENDAR_UNTIL, sheet_name: str = "Calendar") -> int:
    """
    The transit / RE-FA formulas count working days with SUMIFS over the Calendar sheet
    (DATE | WEEKDAY | DAYS=1 for a working day). Dates past the end of that list count as 0,
    so make sure it runs to `until`. New days follow the workbook's own pattern from its last
    365 days (e.g. Mon-Fri, or all 7 days for Cornerstone/Rocket). Returns rows added.
    """
    wb = load_workbook(path)
    if sheet_name not in wb.sheetnames:
        return 0
    ws = wb[sheet_name]
    last_row = ws.max_row
    while last_row > 1 and not isinstance(ws.cell(last_row, 1).value, datetime):
        last_row -= 1
    last = ws.cell(last_row, 1).value
    if not isinstance(last, datetime) or last.date() >= until:
        return 0

    # working-day pattern per weekday, by majority over the last 365 days
    votes = {wd: {} for wd in range(7)}
    for r in range(max(2, last_row - 364), last_row + 1):
        d, v = ws.cell(r, 1).value, ws.cell(r, 3).value
        if isinstance(d, datetime):
            votes[d.weekday()][v] = votes[d.weekday()].get(v, 0) + 1
    pattern = {wd: (max(c, key=c.get) if c else (1 if wd < 5 else None)) for wd, c in votes.items()}

    fmt = ws.cell(last_row, 1).number_format
    added, d, r = 0, last.date() + timedelta(days=1), last_row + 1
    while d <= until:
        ws.cell(r, 1, datetime(d.year, d.month, d.day)).number_format = fmt
        ws.cell(r, 2, d.isoweekday() % 7 + 1)  # Excel WEEKDAY(): Sunday = 1 ... Saturday = 7
        ws.cell(r, 3, pattern[d.weekday()])
        d += timedelta(days=1)
        r += 1
        added += 1
    wb.save(path)
    return added


# Formula columns to fill down, per partner (unchanged from the Windows version)
DELIVERED_FORMULA_COLS = {
    "AAFES": ("BR", "CG"),
    "Abbyson": ("BX", "CN"),
    "Article": ("CB", "CS"),
    "BTX": ("CA", "CR"),
    "Crate": ("CB", "CO"),
    "Cornerstone": ("BS", "CM"),
    "Rocket": ("BS", "CM"),
    "Design": ("BZ", "CQ"),
    "Eshipping": ("CA", "CR"),
    "FragilePAK": ("CA", "CR"),
    "Harbor": ("CA", "CS"),
    "FragilePakDM": ("CJ", "CZ"),
    "Life": ("CA", "CR"),
    "LoveSac": ("CA", "CR"),
    "InExpress": ("CB", "CS"),
    "Havenly": ("CB", "CS"),
    "Poly": ("CB", "CS"),
    "Surya": ("BZ", "CQ"),
    "TempurSealy": ("CB", "CS"),
}
US_DATE_RE = re.compile(r"^(0[1-9]|1[0-2])-(0[1-9]|[12]\d|3[01])-(19|20)\d\d$")  # MM-DD-YYYY

ORDERS_COL_M = ("Abbyson", "BTX", "Cornerstone", "Rocket", "Eshipping", "FragilePAK",
                "FragilePakDM", "Harbor", "Life", "LoveSac", "TempurSealy")
ORDERS_COL_N = ("Article", "Design", "Surya", "InExpress", "Havenly","Poly")


def populate_sheet_from_dicts(
    data: List[Dict[str, Any]],
    path: str,
    sheet_name: str,
    start_row: int = 3,
    make_backup: bool = False,
    partner: str = "",
):
    #return
    if make_backup:
        _backup(path)

    if not data:
        return
    time_columns = {"TimeWindow Start", "TimeWindow End", "Delivery Actual Arrive Time", "Delivery Actual Depart Time"}
    time_format = "h:mm:ss AM/PM"  # Excel format
    wb = load_workbook(path)
    ws = wb[sheet_name]

    columns = list(data[0].keys())
    row_idx = start_row

    for record in data:
        for col_idx, key in enumerate(columns, start=1):
            value = record.get(key)
            us_date = False

            # 1. Handle NULL
            if value in (None, "", "NULL"):
                value = "NULL"
            elif isinstance(value, str):
                val = value.strip()
                # 2. Boolean conversion
                if US_DATE_RE.match(val):
                    # SQL sends some dates as US text ("10-28-2026"). Excel on a Mac set to UK
                    # format can't read those (or swaps day/month), which zeroes RE-FA etc.
                    # Store a real date shown exactly as before, so it works whatever the region.
                    value = datetime(int(val[6:]), int(val[:2]), int(val[3:5]))
                    us_date = True
                elif val.upper() == "FALSE":
                    value = False
                elif val.upper() == "TRUE":
                    value = True
                else:
                    # 3. Try numeric conversion safely
                    no_comma = val.replace(",", "")
                    try:
                        if "." not in no_comma:
                            value = int(no_comma)
                        else:
                            value = float(no_comma)
                    except ValueError:
                        value = val  # not numeric -> keep original string
            cell = ws.cell(row=row_idx, column=col_idx, value=value)
            # (Windows version set this on `ws.cell` by mistake, which would crash)
            if us_date:
                cell.number_format = "mm-dd-yyyy"
            elif key in time_columns and isinstance(value, datetime):
                cell.number_format = time_format
        row_idx += 1

    # before saving let's copy formulas
    start_col, end_col = "1", None
    if sheet_name == "Delivered and Approved" and partner in DELIVERED_FORMULA_COLS:
        start_col, end_col = DELIVERED_FORMULA_COLS[partner]
    if sheet_name == "Orders":
        if partner in ORDERS_COL_M:
            start_col, end_col = "M", "M"
        if partner in ORDERS_COL_N:
            start_col, end_col = "N", "N"

    start_data_row = 3
    formula_row = 2
    if start_col != "1":
        start_col_idx = column_index_from_string(start_col.upper())
        end_col_idx = column_index_from_string(end_col.upper())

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
                dest_cell.value = Translator(src_cell.value, origin=src_cell.coordinate).translate_formula(
                    dest_cell.coordinate
                )
                dest_cell.number_format = src_cell.number_format

    wb.save(path)


def read_sql_file_safe(path) -> str:
    """Reads SQL file using multiple encodings to avoid decode errors."""
    for enc in ("utf-8", "utf-8-sig", "cp1252", "latin-1"):  # cp1252 = Windows / SSMS
        try:
            with open(path, "r", encoding=enc) as f:
                return f.read()
        except UnicodeDecodeError:
            continue
    with open(path, "r", encoding="latin-1", errors="replace") as f:
        return f.read()


def _find_file_ci(folder, name) -> Optional[Path]:
    """Find a file by name ignoring upper/lower case (Windows never cared)."""
    folder = Path(folder)
    exact = folder / name
    if exact.exists():
        return exact
    for f in folder.iterdir():
        if f.name.lower() == name.lower():
            return f
    return None


GETDATE_RE = re.compile(r"\bGETDATE\s*\(\s*\)", re.IGNORECASE)


def sql_as_of(sql: str, as_of: Optional[datetime]) -> str:
    """
    The .sql files take their date window from the server's GETDATE() (= the day they run).
    Replace it with the report's Monday so a run on any day of the week returns exactly what
    a Monday run would. The .sql files themselves are not changed.
    """
    if as_of is None:
        return sql
    return GETDATE_RE.sub(f"CAST('{as_of:%Y-%m-%dT%H:%M:%S}' AS DATETIME)", sql)


def Populate_excels_with_new_data(target_folder, sql_folder, only: Optional[str] = None,
                                  as_of: Optional[datetime] = None):
    target_folder = Path(target_folder)
    excel_files = sorted(f.name for f in target_folder.iterdir() if _is_workbook(f.name) and _wanted(f.name, only))

    for excel_file in excel_files:
        try:
            # --- derive key name from first word ---
            prefix = excel_file.split()[0]
            excel_path = str(target_folder / excel_file)
            print(f"Populating Data From Database: {excel_file}")

            for sql_suffix, sheet in (("NQR", "Delivered and Approved"), ("Orders", "Orders")):
                sql_path = _find_file_ci(sql_folder, f"{prefix}_{sql_suffix}.sql")
                if sql_path is None:
                    print(f"Missing {sql_suffix} SQL for {prefix}")
                    continue
                t0 = time.perf_counter()
                rows = AefasNQRQuery.query_sql_server(sql_as_of(read_sql_file_safe(sql_path), as_of))
                t1 = time.perf_counter()
                populate_sheet_from_dicts(rows, excel_path, sheet, start_row=2, make_backup=False, partner=prefix)
                print(f"    {sheet}: {len(rows)} rows (query {t1 - t0:.1f}s, write {time.perf_counter() - t1:.1f}s)")

        except Exception as e:
            print(f"Error processing {excel_file}: {e}")


# --------------------------------------------------------------------------
# Weekly roll-forward
# --------------------------------------------------------------------------
RANGE_RE = re.compile(r"(\d{2}-\d{2}-\d{2})\s+to\s+(\d{2}-\d{2}-\d{2})")


def next_week_path(source_path) -> Path:
    """
    .../NQR/20261026/formulas/X 10-18-26 to 10-24-26 Formulas.xlsx
 -> .../NQR/20261102/formulas/X 10-25-26 to 10-31-26 Formulas.xlsx
    """
    source_path = Path(source_path)
    date_dir = next((p for p in source_path.parents if re.fullmatch(r"\d{8}", p.name)), None)
    range_match = RANGE_RE.search(source_path.name)
    if date_dir is None or not range_match:
        raise ValueError(f"source_path format unexpected: {source_path}")

    folder_new = (datetime.strptime(date_dir.name, "%Y%m%d") + timedelta(days=7)).strftime("%Y%m%d")
    d1_new = (datetime.strptime(range_match.group(1), "%m-%d-%y") + timedelta(days=7)).strftime("%m-%d-%y")
    d2_new = (datetime.strptime(range_match.group(2), "%m-%d-%y") + timedelta(days=7)).strftime("%m-%d-%y")

    new_name = RANGE_RE.sub(f"{d1_new} to {d2_new}", source_path.name)
    return date_dir.parent / folder_new / source_path.parent.relative_to(date_dir) / new_name


def prepare_excels(source_folder, only: Optional[str] = None, app=None):
    #return
    source_folder = Path(source_folder)
    with excel_app(app) as xl:
        for source_path in sorted(source_folder.iterdir()):
            if not _is_workbook(source_path.name, (".xlsx", ".xls")) or not _wanted(source_path.name, only):
                continue
            print(f"Preparing Excel File : {source_path}")
            target_path = next_week_path(source_path)
            target_path.parent.mkdir(parents=True, exist_ok=True)

            # force replace if destination exists
            if target_path.exists():
                try:
                    os.chmod(target_path, stat.S_IREAD | stat.S_IWRITE)
                except Exception:
                    pass
                target_path.unlink()
            shutil.copy2(source_path, target_path)
            target = str(target_path)

            start = time.perf_counter()
            copy_last_column_to_next(target, app=xl)
            print(f"    copy_last_column_to_next took {time.perf_counter() - start:.3f} seconds")

            start = time.perf_counter()
            replace_second_last_column_with_values_excel(target, app=xl)
            print(f"    replace_second_last_column_with_values took {time.perf_counter() - start:.3f} seconds")

            start = time.perf_counter()
            delete_rows_from_3_to_end(target, "Delivered and Approved")
            print(f"    delete_rows_from_3_to_end Delivered and approved took {time.perf_counter() - start:.3f} seconds")

            start = time.perf_counter()
            delete_rows_from_3_to_end(target, "Orders")
            print(f"    delete_rows_from_3_to_end Orders took {time.perf_counter() - start:.3f} seconds")

            added = extend_calendar(target)
            if added:
                print(f"    Calendar extended by {added} days to {CALENDAR_UNTIL:%d %b %Y}")


# --------------------------------------------------------------------------
# Main
# --------------------------------------------------------------------------
class _Tee:
    """Write everything printed to the screen into a log file as well."""

    def __init__(self, *streams):
        self.streams = streams

    def write(self, data):
        for st in self.streams:
            st.write(data)
            st.flush()

    def flush(self):
        for st in self.streams:
            st.flush()


def _start_log(name: str) -> Path:
    log_dir = SCRIPT_DIR / "logs"
    log_dir.mkdir(exist_ok=True)
    log_path = log_dir / f"{name}_{datetime.now():%Y%m%d_%H%M%S}.log"
    f = open(log_path, "w", encoding="utf-8", buffering=1)
    sys.stdout = _Tee(sys.__stdout__, f)
    sys.stderr = _Tee(sys.__stderr__, f)
    return log_path


def _clean_staging():
    """Remove leftovers in Excel's private folder from a run that was stopped half-way."""
    d = _staging_dir()
    if d is None:
        return
    for f in d.iterdir():
        try:
            f.unlink()
        except OSError:
            pass




def main(argv=None):
    ap = argparse.ArgumentParser(description="Weekly NQR Excel refresh (macOS)")
    ap.add_argument("--base-dir", default=os.environ.get("NQR_BASE_DIR", str(DEFAULT_BASE_DIR)),
                    help="the NQR folder (default: parent of this Python folder)")
    ap.add_argument("--sql-dir", help="folder with the .sql files (default: <base-dir>/sql)")
    ap.add_argument("--date", help="any day (YYYYMMDD) in the week to produce; the report is built for that "
                                   "week's Monday from the previous Monday's workbooks (default: today)")
    #ap.add_argument("--steps", default="prepare,populate,finalize,xlsb",
    #                help="comma list from: prepare,populate,finalize,xlsb (default: all of them)")
    ap.add_argument("--steps", default="prepare,populate,finalize,xlsb",
                    help="comma list from: prepare,populate,finalize,xlsb (default: all of them)")
    ap.add_argument("--live-sql-dates", action="store_true",
                    help="let the SQL use the server's real today (GETDATE) instead of the report's Monday")
    ap.add_argument("--only", help="only workbooks whose file name starts with this, e.g. AAFES")
    ap.add_argument("--log-name", default="nqr", help="log file name prefix (logs/<name>_<time>.log)")
    args = ap.parse_args(argv)
    log_path = _start_log(args.log_name)
    ALL_STEPS = ("prepare", "populate", "finalize", "xlsb")
    #ALL_STEPS = ("finalize", "xlsb")

    steps = [s.strip().lower() for s in args.steps.split(",") if s.strip()]
    bad = [s for s in steps if s not in ALL_STEPS]
    if bad:
        ap.error(f"unknown step(s): {', '.join(bad)}")

    now = datetime.now()
    run_date = datetime.strptime(args.date, "%Y%m%d") if args.date else now
    # This week's Monday is the report folder; last week's Monday is the source.
    this_monday = (run_date - timedelta(days=run_date.weekday())).replace(
        hour=now.hour, minute=now.minute, second=now.second, microsecond=0)
    last_monday = this_monday - timedelta(days=7)
    sql_today = None if args.live_sql_dates else this_monday

    base = Path(args.base_dir).expanduser().resolve()
    date_folder = last_monday.strftime("%Y%m%d")
    newdate = this_monday.strftime("%Y%m%d")

    Source_folder = base / date_folder / "formulas"
    target_folder = base / newdate / "formulas"
    sql_folder = Path(args.sql_dir).expanduser().resolve() if args.sql_dir else base / "sql"
    final_folder = base / newdate / "final"

    print(f"Started    : {datetime.now():%Y-%m-%d %H:%M:%S}   (log: Python/logs/{log_path.name})")
    print(f"NQR folder : {base}")
    print(f"Report week: Monday {this_monday:%d %b %Y}  (source: Monday {last_monday:%d %b %Y})")
    print(f"SQL 'today': {'server clock (live)' if sql_today is None else f'{sql_today:%a %d %b %Y}'}")
    print(f"Last week  : {Source_folder}")
    print(f"This week  : {target_folder}" + ("   <- exists, files will be replaced"
                                               if target_folder.exists() and "prepare" in steps else ""))
    print(f"SQL folder : {sql_folder}")
    print(f"Steps      : {', '.join(steps)}" + (f"   (only: {args.only})" if args.only else ""))

    if "prepare" not in steps and not target_folder.exists():
        print(f"\nThis week's folder does not exist yet: {target_folder}\n"
              f"Run the full run (with prepare) to create it from last week's workbooks, "
              f"or use --date YYYYMMDD for an existing week.")
        return
    if "prepare" in steps and not Source_folder.exists():
        print(f"\nLast week's folder does not exist: {Source_folder}\n"
              f"The source is the Monday before the report week; use --date YYYYMMDD to pick another week.")
        return

    t_all = time.perf_counter()
    if "populate" in steps:
        AefasNQRQuery.ensure_odbc_openssl()  # repair the SQL driver's OpenSSL link if Homebrew reset it
    if any(st in steps for st in ("prepare", "finalize", "xlsb")):
        _clean_staging()
    needs_excel = any(s in steps for s in ("prepare", "finalize", "xlsb"))
    with (excel_app() if needs_excel else _null_ctx()) as xl:
        if "prepare" in steps:
            prepare_excels(Source_folder, only=args.only, app=xl)
        if "populate" in steps:
            Populate_excels_with_new_data(target_folder, sql_folder, only=args.only, as_of=sql_today)
        if "finalize" in steps:
            finalize_excels(target_folder, final_folder, only=args.only, app=xl)
        if "xlsb" in steps:
            convert_xlsx_to_xlsb(target_folder, only=args.only, app=xl)
    print(f"Done in {time.perf_counter() - t_all:.1f} seconds")
    print(f"Output     : {target_folder}")
    print(f"             {final_folder}")
    print(f"             {target_folder.parent / 'formulas_xlsb'}")


@contextmanager
def _null_ctx():
    yield None


if __name__ == "__main__":
    main()
