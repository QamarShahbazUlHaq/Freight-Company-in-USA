#!/usr/bin/env python3
"""
Five9 Customer Care report loader.

Daily job:
  1. Find today's Five9 report files (modified today) in the reports folder.
  2. Move them to the landing folder.
  3. Parse each file and load it into SQL Server (one file feeds several tables).
  4. Move successfully loaded files to the archive folder.

Every failure is logged, written to dbo.Five9_LoadLog and e-mailed.

Supported reports
  Customer_Care_Agent_Performance(*).xls
      -> Five9_AgentPerformance          one row per agent per call type
      -> Five9_AgentPerformance_Summary  agent subtotal rows + grand total
  Customer_Care_Agent_Productivity(*).xls
      -> Five9_AgentProductivity         one row per agent per call type (pivot is unpivoted,
                                         so new call types never change the table layout)
      -> Five9_AgentProductivity_Summary agent-group totals + grand total per call type

Durations (HH:MM:SS, may exceed 24h) are stored as whole seconds in *_Sec columns.
"-", "Avg: -" and blank cells are stored as NULL.

Re-loading a file for a report date that is already in the database replaces that
date's rows, so re-runs and re-sent files are safe.

Usage
  python five9_loader.py                         normal daily run
  python five9_loader.py --date 2026-10-13       pick up files modified on another day
  python five9_loader.py --dry-run               parse today's files, no DB, no moves, no e-mail
  python five9_loader.py --dry-run --file X.xls --csv-out out/   parse one file, dump CSVs
"""
from __future__ import annotations

import argparse
import configparser
import csv
import html
import json
import logging
import math
import os
import re
import shutil
import smtplib
import socket
import sys
import tempfile
import time
import traceback
from collections import OrderedDict
from contextlib import contextmanager
from dataclasses import dataclass, field
from datetime import date, datetime, timedelta, time as dtime
from email.mime.multipart import MIMEMultipart
from email.mime.text import MIMEText
from pathlib import Path, PurePosixPath

log = logging.getLogger("five9_loader")

SCRIPT_DIR = Path(__file__).resolve().parent
DEFAULT_CONFIG = SCRIPT_DIR /  "config/five9.ini"
CONFIG: configparser.ConfigParser | None = None  # set in main(); read by send_email()

MAX_WARNINGS_PER_FILE = 50


class ReportError(Exception):
    """The file is not in the expected Five9 layout."""


# --------------------------------------------------------------------------------------
# Report / table definitions
# --------------------------------------------------------------------------------------

REPORT_TYPES = OrderedDict(
    PERFORMANCE={
        "title": "Customer Care Agent Performance",
        "pattern": re.compile(r"customer[\s_]*care[\s_]*agent[\s_]*performance", re.I),
        "tables": ("Five9_AgentPerformance", "Five9_AgentPerformance_Summary"),
    },
    PRODUCTIVITY={
        "title": "Customer Care Agent Productivity",
        "pattern": re.compile(r"customer[\s_]*care[\s_]*agent[\s_]*productivity", re.I),
        "tables": ("Five9_AgentProductivity", "Five9_AgentProductivity_Summary"),
    },
)

LOG_TABLE = "Five9_LoadLog"

# Fixed descriptive columns per table. Metric columns are added from the file headers.
TABLE_BASE_COLUMNS = {
    "Five9_AgentPerformance": [
        ("AgentName", "NVARCHAR(255)"),
        ("CallType", "NVARCHAR(100)"),
    ],
    "Five9_AgentPerformance_Summary": [
        ("RowType", "NVARCHAR(20)"),
        ("AgentName", "NVARCHAR(255)"),
        ("AgentRecordCount", "INT"),
    ],
    "Five9_AgentProductivity": [
        ("AgentGroup", "NVARCHAR(255)"),
        ("Agent", "NVARCHAR(255)"),
        ("Agent_First_Name", "NVARCHAR(255)"),
        ("Agent_Last_Name", "NVARCHAR(255)"),
        ("CallType", "NVARCHAR(100)"),
    ],
    "Five9_AgentProductivity_Summary": [
        ("RowType", "NVARCHAR(20)"),
        ("AgentGroup", "NVARCHAR(255)"),
        ("GroupRecordCount", "INT"),
        ("CallType", "NVARCHAR(100)"),
    ],
}

# Headers seen in the sample files - used so the tables are created with every known
# column on day one (even if the first file loaded is an empty holiday file).
KNOWN_PERFORMANCE_HEADERS = [
    "CALLS count", "TALK TIME", "Average TALK TIME", "AFTER CALL WORK TIME",
    "Average AFTER CALL WORK TIME", "HOLD TIME", "Average HOLD TIME", "HANDLE TIME",
    "Average HANDLE TIME", "LOGIN TIME", "NOT READY TIME", "WAIT TIME",
    "OCCUPANCY (LOGIN LESS WAIT)", "UTILIZATION (LOGIN LESS WAIT AND NOT READY)",
    "AGENT DISCONNECTS FIRST count",
]
KNOWN_PRODUCTIVITY_HEADERS = [
    "CALLS count", "Average HANDLE TIME", "CONSULTS count", "Average CONSULT TIME",
]

KIND_SQL = {"int": "INT", "sec": "INT", "decimal": "DECIMAL(18,4)", "text": "NVARCHAR(4000)"}

NO_CALL_TYPE = "(No Call Type)"  # Performance report shows agent-state-only rows as "-"


def column_for(header) -> tuple[str, str]:
    """Map a Five9 column header to (SQL column name, value kind)."""
    text = re.sub(r"\s+", " ", str(header)).strip()
    words = re.findall(r"[A-Za-z0-9]+", text)
    upper = [w.upper() for w in words]
    if "COUNT" in upper:
        kind = "int"
    elif "TIME" in upper or upper[:1] in (["OCCUPANCY"], ["UTILIZATION"]):
        kind = "sec"
    elif "%" in text or {"PERCENT", "PCT", "RATE", "LEVEL"} & set(upper):
        kind = "decimal"
    else:
        kind = "text"
    parts = ["Avg" if w.upper() == "AVERAGE" else w.capitalize() for w in words]
    if kind == "sec":
        parts.append("Sec")
    name = "_".join(parts)[:120] or "Unnamed"
    if name[0].isdigit():
        name = "C_" + name
    return name, kind


def known_metric_columns(headers) -> "OrderedDict[str, str]":
    cols = OrderedDict()
    for h in headers:
        name, kind = column_for(h)
        cols[name] = KIND_SQL[kind]
    return cols


KNOWN_METRICS = {
    "Five9_AgentPerformance": known_metric_columns(KNOWN_PERFORMANCE_HEADERS),
    "Five9_AgentPerformance_Summary": known_metric_columns(KNOWN_PERFORMANCE_HEADERS),
    "Five9_AgentProductivity": known_metric_columns(KNOWN_PRODUCTIVITY_HEADERS),
    "Five9_AgentProductivity_Summary": known_metric_columns(KNOWN_PRODUCTIVITY_HEADERS),
}


def identify_report_type(text: str) -> str | None:
    for rtype, spec in REPORT_TYPES.items():
        if spec["pattern"].search(text or ""):
            return rtype
    return None


# --------------------------------------------------------------------------------------
# Parsed data containers
# --------------------------------------------------------------------------------------

@dataclass
class TableData:
    name: str
    columns: "OrderedDict[str, str]"  # column -> SQL type
    rows: list = field(default_factory=list)

    def add_column(self, name: str, sql_type: str):
        if name.lower() not in {c.lower() for c in self.columns}:
            self.columns[name] = sql_type


@dataclass
class ParsedReport:
    report_type: str
    source_file: str
    title: str | None = None
    criteria: dict = field(default_factory=OrderedDict)
    filters: list = field(default_factory=list)
    report_start: datetime | None = None
    report_end: datetime | None = None
    timezone: str | None = None
    generated_on: date | None = None
    tables: "OrderedDict[str, TableData]" = field(default_factory=OrderedDict)
    warnings: list = field(default_factory=list)

    @property
    def report_date(self) -> date | None:
        return self.report_start.date() if self.report_start else None

    def warn(self, msg: str):
        if len(self.warnings) < MAX_WARNINGS_PER_FILE:
            self.warnings.append(msg)
        elif len(self.warnings) == MAX_WARNINGS_PER_FILE:
            self.warnings.append("... further warnings suppressed")
        log.warning("%s: %s", self.source_file, msg)

    def new_table(self, name: str) -> TableData:
        cols = OrderedDict(TABLE_BASE_COLUMNS[name])
        for c, t in KNOWN_METRICS[name].items():
            cols[c] = t
        self.tables[name] = TableData(name, cols)
        return self.tables[name]

    def row_counts(self) -> dict:
        return {name: len(t.rows) for name, t in self.tables.items()}


# --------------------------------------------------------------------------------------
# Cell / value helpers
# --------------------------------------------------------------------------------------

NULL_TOKENS = {"", "-", "--", "n/a", "na", "null", "none", "nan"}
TIME_RE = re.compile(r"^(-)?(\d+):(\d{1,2}):(\d{1,2})(?:\.\d+)?$")
MMSS_RE = re.compile(r"^(-)?(\d+):(\d{1,2})$")
GROUP_RE = re.compile(
    r"^(?P<label>[A-Za-z][A-Za-z /_-]*?)\s*:\s*(?P<value>.*?)\s*\((?P<count>[\d,]+)\s+records?\)\s*$",
    re.I,
)
FOOTER_DATE_RE = re.compile(r"^\d{1,2}-[A-Za-z]{3}-\d{4}$")
FIVE9_DT_RE = re.compile(
    r"^(?P<dt>[A-Za-z]{3,9}\.? \d{1,2}, \d{4} \d{1,2}:\d{2}(?::\d{2})? [AP]M)\s*(?P<tz>.*)$", re.I
)


def clean_cell(v):
    """Normalise a raw cell: blanks/NaN -> None, strings stripped."""
    if v is None:
        return None
    if isinstance(v, float) and math.isnan(v):
        return None
    if isinstance(v, str):
        v = v.replace("\xa0", " ").strip()
        return v or None
    return v


def nonempty(row) -> "OrderedDict[int, object]":
    return OrderedDict((i, v) for i, v in enumerate(row) if v is not None)


def cell(row, i):
    return row[i] if i < len(row) else None


def first_value(cells):
    return cells[min(cells)] if cells else None


def strip_avg(v):
    if isinstance(v, str):
        v = re.sub(r"^\s*avg\s*:\s*", "", v, flags=re.I).strip()
        if v.lower() in NULL_TOKENS:
            return None
    return v


def to_seconds(v):
    v = strip_avg(v)
    if v is None:
        return None
    if isinstance(v, bool):
        raise ValueError(f"not a duration: {v!r}")
    if isinstance(v, timedelta):
        return int(round(v.total_seconds()))
    if isinstance(v, dtime):
        return v.hour * 3600 + v.minute * 60 + v.second
    if isinstance(v, (int, float)):
        # Excel stores a time cell as a fraction of a day; plain numbers are seconds.
        return int(round(v * 86400)) if 0 <= v < 1 else int(round(v))
    s = str(v).replace(",", "")
    m = TIME_RE.match(s)
    if m:
        secs = int(m.group(2)) * 3600 + int(m.group(3)) * 60 + int(m.group(4))
        return -secs if m.group(1) else secs
    m = MMSS_RE.match(s)
    if m:
        secs = int(m.group(2)) * 60 + int(m.group(3))
        return -secs if m.group(1) else secs
    raise ValueError(f"not a duration: {v!r}")


def to_int(v):
    v = strip_avg(v)
    if v is None:
        return None
    if isinstance(v, bool):
        return int(v)
    if isinstance(v, (int, float)):
        return int(round(v))
    return int(round(float(str(v).replace(",", ""))))


def to_decimal(v):
    v = strip_avg(v)
    if v is None:
        return None
    if isinstance(v, (int, float)) and not isinstance(v, bool):
        return float(v)
    return float(str(v).replace(",", "").replace("%", "").strip())


def to_text(v, max_len: int = 4000):
    if v is None:
        return None
    if isinstance(v, float) and v.is_integer():
        v = int(v)
    if isinstance(v, (datetime, date)):
        v = v.isoformat()
    s = str(v).strip()
    return s[:max_len] if s else None


CONVERTERS = {"int": to_int, "sec": to_seconds, "decimal": to_decimal, "text": to_text}


def convert(value, kind: str, rep: ParsedReport, where: str):
    try:
        return CONVERTERS[kind](value)
    except (ValueError, TypeError, OverflowError):
        rep.warn(f"{where}: could not read {value!r} as {kind}; stored NULL")
        return None


def parse_five9_datetime(text):
    if isinstance(text, datetime):
        return text, None
    if not text:
        return None, None
    m = FIVE9_DT_RE.match(str(text).strip())
    if not m:
        return None, None
    dt_txt = re.sub(r"\s+", " ", m.group("dt").replace(".", ""))
    for fmt in ("%b %d, %Y %I:%M:%S %p", "%b %d, %Y %I:%M %p",
                "%B %d, %Y %I:%M:%S %p", "%B %d, %Y %I:%M %p"):
        try:
            return datetime.strptime(dt_txt, fmt), (m.group("tz").strip() or None)
        except ValueError:
            continue
    return None, None


def footer_date(cells):
    """Five9 puts the generation date alone in the first column at the bottom."""
    if len(cells) != 1:
        return None
    v = first_value(cells)
    if isinstance(v, datetime):
        return v.date()
    if isinstance(v, str) and FOOTER_DATE_RE.match(v):
        try:
            return datetime.strptime(v, "%d-%b-%Y").date()
        except ValueError:
            return None
    return None


def group_header(cells):
    """'AGENT NAME: Tobias Sharp (10 records)' -> (label, value or None, count)."""
    if len(cells) != 1:
        return None
    v = first_value(cells)
    if not isinstance(v, str):
        return None
    m = GROUP_RE.match(v)
    if not m:
        return None
    value = m.group("value").strip()
    return (m.group("label").strip().upper(),
            None if value.lower() in NULL_TOKENS else value,
            int(m.group("count").replace(",", "")))


def find_row(grid, predicate, start: int = 0):
    for r in range(start, len(grid)):
        cells = nonempty(grid[r])
        if cells and predicate(cells):
            return r
    return None


def has_cell_text(cells, text: str) -> bool:
    return any(isinstance(v, str) and v.upper() == text for v in cells.values())


# --------------------------------------------------------------------------------------
# File reading
# --------------------------------------------------------------------------------------

def read_grid(path: Path) -> list[list]:
    """Return the first sheet of the file as a list of rows of cleaned cell values."""
    ext = path.suffix.lower()
    if ext == ".xls":
        import xlrd
        try:
            wb = xlrd.open_workbook(str(path), on_demand=True)
        except Exception as exc:  # xlrd raises several unrelated types for corrupt files
            raise ReportError(f"cannot open as an .xls workbook: {exc}") from exc
        try:
            if wb.nsheets == 0:
                raise ReportError("workbook has no sheets")
            sh = wb.sheet_by_index(0)
            grid = []
            for r in range(sh.nrows):
                row = []
                for c in range(sh.ncols):
                    ctype, v = sh.cell_type(r, c), sh.cell_value(r, c)
                    if ctype in (xlrd.XL_CELL_EMPTY, xlrd.XL_CELL_BLANK, xlrd.XL_CELL_ERROR):
                        v = None
                    elif ctype == xlrd.XL_CELL_DATE:
                        try:
                            v = xlrd.xldate_as_datetime(v, wb.datemode)
                        except Exception:
                            pass
                    elif ctype == xlrd.XL_CELL_BOOLEAN:
                        v = bool(v)
                    row.append(clean_cell(v))
                grid.append(row)
        finally:
            wb.release_resources()
        return grid
    if ext in (".xlsx", ".xlsm"):
        import openpyxl
        try:
            wb = openpyxl.load_workbook(path, read_only=True, data_only=True)
        except Exception as exc:
            raise ReportError(f"cannot open as an .xlsx workbook: {exc}") from exc
        try:
            ws = wb.worksheets[0]
            return [[clean_cell(v) for v in row] for row in ws.iter_rows(values_only=True)]
        finally:
            wb.close()
    if ext == ".csv":
        with open(path, newline="", encoding="utf-8-sig", errors="replace") as fh:
            return [[clean_cell(v) for v in row] for row in csv.reader(fh)]
    raise ReportError(f"unsupported file type '{ext}'")


# --------------------------------------------------------------------------------------
# Parsers
# --------------------------------------------------------------------------------------

def parse_metadata(grid, stop_row: int, rep: ParsedReport):
    """Title, 'Report Criteria' key/value pairs and advanced filters above the data."""
    for r in range(stop_row):
        cells = nonempty(grid[r])
        if not cells:
            continue
        vals = [to_text(v) for v in cells.values()]
        if rep.title is None:
            rep.title = vals[0]
            continue
        low = vals[0].lower()
        if low.startswith("report criteria") or low.startswith("advanced filter"):
            continue
        if len(vals) >= 2 and vals[0].endswith(":"):
            rep.criteria[vals[0].rstrip(":").strip()] = " ".join(vals[1:])
        elif len(vals) >= 3 and re.fullmatch(r"\d+", vals[0]):
            rep.filters.append(" ".join(vals[1:]))

    rep.report_start, rep.timezone = parse_five9_datetime(rep.criteria.get("Start"))
    rep.report_end, end_tz = parse_five9_datetime(rep.criteria.get("End"))
    rep.timezone = rep.timezone or end_tz


def build_metric_columns(header_cells, table: TableData, rep: ParsedReport, used=None):
    """[(col_index, column_name, kind)] for a header row; registers new columns on the table."""
    used = used if used is not None else set()
    cols = []
    for c, header in header_cells.items():
        name, kind = column_for(header)
        base, n = name, 2
        while name.lower() in used:
            name = f"{base}_{n}"
            n += 1
        used.add(name.lower())
        if name.lower() not in {k.lower() for k in table.columns}:
            rep.warn(f"new column '{header}' found in file -> {table.name}.{name}")
        table.add_column(name, KIND_SQL[kind])
        cols.append((c, name, kind))
    return cols


def parse_performance(grid, rep: ParsedReport):
    detail = rep.new_table("Five9_AgentPerformance")
    summary = rep.new_table("Five9_AgentPerformance_Summary")

    hdr = find_row(grid, lambda cells: has_cell_text(cells, "CALL TYPE"))
    if hdr is None:
        raise ReportError("header row containing 'CALL TYPE' not found")
    parse_metadata(grid, hdr, rep)

    hdr_cells = nonempty(grid[hdr])
    ct_col = next(c for c, v in hdr_cells.items() if isinstance(v, str) and v.upper() == "CALL TYPE")
    metric_cells = OrderedDict((c, v) for c, v in hdr_cells.items() if c != ct_col)
    metrics = build_metric_columns(metric_cells, detail, rep)
    for _, name, kind in metrics:
        summary.add_column(name, KIND_SQL[kind])

    agent, agent_records, in_block = None, None, False
    for r in range(hdr + 1, len(grid)):
        row = grid[r]
        cells = nonempty(row)
        if not cells:
            continue
        grp = group_header(cells)
        if grp:
            label, value, count = grp
            if label != "AGENT NAME":
                rep.warn(f"row {r + 1}: unexpected grouping '{label}', treated as agent name")
            if in_block:
                rep.warn(f"row {r + 1}: agent '{agent}' has no subtotal row")
            agent, agent_records, in_block = value, count, True
            continue
        gen = footer_date(cells)
        if gen:
            rep.generated_on = gen
            continue
        if not any(c in cells for c, _, _ in metrics):
            rep.warn(f"row {r + 1}: unrecognised row skipped: {list(cells.values())[:3]}")
            continue

        values = {name: convert(cell(row, c), kind, rep, f"row {r + 1} {name}")
                  for c, name, kind in metrics}
        call_type = cells.get(ct_col)
        if call_type is not None:
            if not in_block:
                rep.warn(f"row {r + 1}: detail row outside an agent block")
            ct = to_text(call_type)
            detail.rows.append({"AgentName": agent,
                                "CallType": NO_CALL_TYPE if ct in ("-", "--") else ct,
                                **values})
        elif in_block:
            in_block = False
            if agent is None and not agent_records:
                continue  # "AGENT NAME: - (0 records)" placeholder on days with no activity
            summary.rows.append({"RowType": "AGENT", "AgentName": agent,
                                 "AgentRecordCount": agent_records, **values})
        else:
            summary.rows.append({"RowType": "GRAND TOTAL", "AgentName": None,
                                 "AgentRecordCount": None, **values})

    if in_block and agent is not None:
        rep.warn(f"agent '{agent}' has no subtotal row")
    _check_performance_totals(rep, detail, summary)


def _check_performance_totals(rep, detail, summary):
    col = "Calls_Count"
    if col not in detail.columns:
        return
    by_agent = {}
    for row in detail.rows:
        by_agent[row["AgentName"]] = by_agent.get(row["AgentName"], 0) + (row.get(col) or 0)
    agent_rows = [s for s in summary.rows if s["RowType"] == "AGENT"]
    for s in agent_rows:
        if s.get(col) is not None and by_agent.get(s["AgentName"], 0) != s[col]:
            rep.warn(f"check: {s['AgentName']} detail calls {by_agent.get(s['AgentName'], 0)} "
                     f"!= subtotal {s[col]}")
    for g in (s for s in summary.rows if s["RowType"] == "GRAND TOTAL"):
        total = sum(s.get(col) or 0 for s in agent_rows)
        if g.get(col) is not None and g[col] != total:
            rep.warn(f"check: grand total calls {g[col]} != sum of agents {total}")


def parse_productivity(grid, rep: ParsedReport):
    detail = rep.new_table("Five9_AgentProductivity")
    summary = rep.new_table("Five9_AgentProductivity_Summary")

    hdr = find_row(grid, lambda cells: has_cell_text(cells, "AGENT"))
    if hdr is None:
        raise ReportError("header row containing 'AGENT' not found")
    parse_metadata(grid, hdr, rep)

    attr_cols = []  # agent attribute columns (AGENT, AGENT FIRST NAME, ...), always text
    for c, header in nonempty(grid[hdr]).items():
        name, _ = column_for(header)
        detail.add_column(name, "NVARCHAR(255)")
        attr_cols.append((c, name))
    attr_idx = {c for c, _ in attr_cols}

    # Rows between the agent header and the first data row: call-type band + metric headers.
    band, data_start = [], len(grid)
    for r in range(hdr + 1, len(grid)):
        cells = nonempty(grid[r])
        if not cells:
            continue
        if any(c in cells for c in attr_idx):
            data_start = r
            break
        band.append(r)

    metrics = []  # (col, name, kind, call_type)
    call_types = []
    if band:
        metric_row = band[-1]
        ct_cells = nonempty(grid[band[0]]) if len(band) >= 2 else OrderedDict()
        if len(band) > 2:
            rep.warn(f"{len(band)} header rows above the data, only the first is used as call type")
        used_by_ct = {}
        for c, header in nonempty(grid[metric_row]).items():
            starts = [k for k in ct_cells if k <= c]
            ct = to_text(ct_cells[max(starts)]) if starts else "ALL"
            if ct not in call_types:
                call_types.append(ct)
            (_, name, kind), = build_metric_columns(
                OrderedDict([(c, header)]), detail, rep, used_by_ct.setdefault(ct, set()))
            summary.add_column(name, KIND_SQL[kind])
            metrics.append((c, name, kind, ct))

    group, group_records, group_open = None, None, False
    for r in range(data_start, len(grid)):
        row = grid[r]
        cells = nonempty(row)
        if not cells:
            continue
        grp = group_header(cells)
        if grp:
            _, group, group_records = grp
            group_open = True
            continue
        gen = footer_date(cells)
        if gen:
            rep.generated_on = gen
            continue

        per_ct = OrderedDict((ct, {}) for ct in call_types)
        for c, name, kind, ct in metrics:
            per_ct[ct][name] = convert(cell(row, c), kind, rep, f"row {r + 1} {ct} {name}")
        attrs = {name: to_text(cell(row, c), 255) for c, name in attr_cols}

        if any(v is not None for v in attrs.values()):
            for ct, vals in per_ct.items():
                if any(v is not None for v in vals.values()):
                    detail.rows.append({"AgentGroup": group, **attrs, "CallType": ct, **vals})
        elif any(c in cells for c, *_ in metrics):
            row_type = "GROUP" if group_open else "GRAND TOTAL"
            for ct, vals in per_ct.items():
                if any(v is not None for v in vals.values()):
                    summary.rows.append({
                        "RowType": row_type,
                        "AgentGroup": group if group_open else None,
                        "GroupRecordCount": group_records if group_open else None,
                        "CallType": ct, **vals})
            group_open = False
        else:
            rep.warn(f"row {r + 1}: unrecognised row skipped: {list(cells.values())[:3]}")

    _check_productivity_totals(rep, detail, summary)


def _check_productivity_totals(rep, detail, summary):
    col = "Calls_Count"
    groups = [s for s in summary.rows if s["RowType"] == "GROUP"]
    for g in groups:
        total = sum(d.get(col) or 0 for d in detail.rows
                    if d["AgentGroup"] == g["AgentGroup"] and d["CallType"] == g["CallType"])
        if g.get(col) is not None and g[col] != total:
            rep.warn(f"check: {g['AgentGroup']}/{g['CallType']} total calls {g[col]} "
                     f"!= sum of agents {total}")


PARSERS = {"PERFORMANCE": parse_performance, "PRODUCTIVITY": parse_productivity}


def parse_report(path: Path, file_name: str) -> ParsedReport:
    rtype = identify_report_type(file_name)
    if rtype is None:
        raise ReportError(f"file name '{file_name}' does not match a known Five9 report")
    grid = read_grid(path)
    if not any(any(v is not None for v in row) for row in grid):
        raise ReportError("file is empty")

    rep = ParsedReport(report_type=rtype, source_file=file_name)
    PARSERS[rtype](grid, rep)

    if identify_report_type(rep.title or "") != rtype:
        raise ReportError(f"report title is '{rep.title}', expected "
                          f"'{REPORT_TYPES[rtype]['title']}'")
    if rep.report_start is None:
        raise ReportError(f"could not read report Start date (criteria: "
                          f"{rep.criteria.get('Start')!r})")
    if rep.report_end and rep.report_end.date() != rep.report_start.date():
        rep.warn(f"report covers {rep.report_start:%Y-%m-%d} to {rep.report_end:%Y-%m-%d}; "
                 f"loaded under ReportDate {rep.report_start:%Y-%m-%d}")
    return rep


# --------------------------------------------------------------------------------------
# File stores (local folders, or the same folders over SFTP)
# --------------------------------------------------------------------------------------

@dataclass
class FileInfo:
    name: str
    path: str
    mtime: datetime
    size: int


def unique_name(name: str, exists) -> str:
    if not exists(name):
        return name
    stem, dot, ext = name.rpartition(".") if "." in name else (name, "", "")
    stamp = datetime.now().strftime("%Y%m%d_%H%M%S")
    candidate, n = f"{stem}_{stamp}{dot}{ext}", 2
    while exists(candidate):
        candidate, n = f"{stem}_{stamp}_{n}{dot}{ext}", n + 1
    return candidate


class LocalStore:
    def __enter__(self):
        return self

    def __exit__(self, *exc):
        return False

    def ensure_dir(self, folder: str):
        Path(folder).mkdir(parents=True, exist_ok=True)

    def list_files(self, folder: str) -> list[FileInfo]:
        out = []
        for p in Path(folder).iterdir():
            if p.is_file():
                st = p.stat()
                ts = st.st_mtime
                if os.name == "nt":
                    # Copying a file on Windows keeps the old modified time but sets a new
                    # created time, so use whichever is later.
                    ts = max(ts, getattr(st, "st_birthtime", st.st_ctime))
                out.append(FileInfo(p.name, str(p), datetime.fromtimestamp(ts), st.st_size))
        return out

    def move(self, f: FileInfo, dest_folder: str) -> FileInfo:
        dest = Path(dest_folder)
        name = unique_name(f.name, lambda n: (dest / n).exists())
        shutil.move(f.path, dest / name)
        return FileInfo(name, str(dest / name), f.mtime, f.size)

    def fetch(self, f: FileInfo) -> Path:
        return Path(f.path)

    def release(self, local: Path | None):
        pass


class SftpStore:
    def __init__(self, cfg: configparser.SectionProxy, work_dir: Path):
        self.cfg = cfg
        self.work_dir = work_dir
        self.client = self.sftp = None

    def __enter__(self):
        import paramiko
        host = self.cfg.get("host", "").strip()
        if not host:
            raise RuntimeError("[sftp] host is not set in config.ini")
        last = None
        for attempt in range(1, 4):
            try:
                self.client = paramiko.SSHClient()
                self.client.load_system_host_keys()
                if self.cfg.get("host_key_policy", "auto_add").lower() == "reject":
                    self.client.set_missing_host_key_policy(paramiko.RejectPolicy())
                else:
                    self.client.set_missing_host_key_policy(paramiko.AutoAddPolicy())
                self.client.connect(host, port=self.cfg.getint("port", 22),
                                    username=self.cfg["username"], password=self.cfg["password"],
                                    timeout=30, banner_timeout=30, auth_timeout=30,
                                    look_for_keys=False, allow_agent=False)
                self.sftp = self.client.open_sftp()
                return self
            except Exception as exc:
                last = exc
                log.warning("SFTP connect attempt %d failed: %s", attempt, exc)
                time.sleep(10 * attempt)
        raise RuntimeError(f"could not connect to SFTP {host}: {last}")

    def __exit__(self, *exc):
        for obj in (self.sftp, self.client):
            try:
                if obj:
                    obj.close()
            except Exception:
                pass
        return False

    def _exists(self, path: str) -> bool:
        try:
            self.sftp.stat(path)
            return True
        except FileNotFoundError:  # other errors (e.g. permission denied) are real failures
            return False

    def ensure_dir(self, folder: str):
        """Create the folder if it is missing. Parents are not created - the account usually
        can't write there, and they already exist (the reports folder sits beside it)."""
        try:
            if self._exists(folder):
                return
        except PermissionError as exc:
            raise RuntimeError(
                f"SFTP user '{self.cfg['username']}' is not allowed to access '{folder}' ({exc}). "
                f"Use an account with read/write access to the Five9 folders.") from exc
        try:
            self.sftp.mkdir(folder)
            log.info("created SFTP folder %s", folder)
        except OSError as exc:
            raise RuntimeError(
                f"SFTP folder '{folder}' does not exist and user '{self.cfg['username']}' is not "
                f"allowed to create it ({exc}). Create it on the server, or point landing_dir / "
                f"archive_dir in the config at folders this user can write to.") from exc

    def list_files(self, folder: str) -> list[FileInfo]:
        import stat
        out = []
        for a in self.sftp.listdir_attr(folder):
            if stat.S_ISREG(a.st_mode or 0):
                out.append(FileInfo(a.filename, str(PurePosixPath(folder) / a.filename),
                                    datetime.fromtimestamp(a.st_mtime or 0), a.st_size or 0))
        return out

    def move(self, f: FileInfo, dest_folder: str) -> FileInfo:
        name = unique_name(f.name, lambda n: self._exists(str(PurePosixPath(dest_folder) / n)))
        dest = str(PurePosixPath(dest_folder) / name)
        try:
            self.sftp.posix_rename(f.path, dest)
        except (IOError, AttributeError):
            self.sftp.rename(f.path, dest)
        return FileInfo(name, dest, f.mtime, f.size)

    def fetch(self, f: FileInfo) -> Path:
        self.work_dir.mkdir(parents=True, exist_ok=True)
        local = Path(tempfile.mkdtemp(dir=self.work_dir)) / f.name
        self.sftp.get(f.path, str(local))
        return local

    def release(self, local: Path | None):
        if local:
            shutil.rmtree(local.parent, ignore_errors=True)


# --------------------------------------------------------------------------------------
# Database
# --------------------------------------------------------------------------------------

def q(name: str) -> str:
    return "[" + name.replace("]", "]]") + "]"


def odbc_value(v: str) -> str:
    v = str(v)
    return "{" + v.replace("}", "}}") + "}" if re.search(r"[;{}\s=]", v) else v


def varchar_len(sql_type: str):
    m = re.match(r"N?VARCHAR\((\d+)\)", sql_type, re.I)
    return int(m.group(1)) if m else None


class Database:
    def __init__(self, cfg: configparser.SectionProxy):
        self.cfg = cfg
        self.schema = cfg.get("schema", "dbo")
        self.conn = None
        self._ready_tables = set()

    def _conn_str(self) -> str:
        import pyodbc
        driver = self.cfg.get("driver", "").strip()
        if not driver:
            names = [d for d in pyodbc.drivers() if "SQL Server" in d]
            if not names:
                raise RuntimeError("no SQL Server ODBC driver installed "
                                   "(install 'ODBC Driver 18 for SQL Server')")
            driver = max(names, key=lambda n: int((re.search(r"\d+", n) or [0])[0]))
        server = self.cfg["server"]
        if self.cfg.get("port", "").strip():
            server = f"{server},{self.cfg['port'].strip()}"
        parts = [f"DRIVER={{{driver}}}", f"SERVER={server}", f"DATABASE={self.cfg['database']}"]
        if self.cfg.get("username", "").strip():
            parts += [f"UID={odbc_value(self.cfg['username'])}",
                      f"PWD={odbc_value(self.cfg.get('password', ''))}"]
        else:
            parts.append("Trusted_Connection=yes")  # Windows / Kerberos authentication
        extra = self.cfg.get("extra", "TrustServerCertificate=yes").strip()
        return ";".join(parts) + (";" + extra if extra else "")

    def connect(self):
        import pyodbc
        conn_str = self._conn_str()
        last = None
        for attempt in range(1, 4):
            try:
                self.conn = pyodbc.connect(conn_str, timeout=30, autocommit=False)
                log.info("connected to SQL Server %s/%s", self.cfg["server"], self.cfg["database"])
                return
            except pyodbc.Error as exc:
                last = exc
                log.warning("DB connect attempt %d failed: %s", attempt, exc)
                time.sleep(10 * attempt)
        raise RuntimeError(f"could not connect to SQL Server {self.cfg['server']}: {last}")

    def ensure_connected(self):
        if self.conn is not None:
            try:
                self.conn.cursor().execute("SELECT 1").fetchall()
                return
            except Exception:
                log.warning("DB connection lost - reconnecting")
                self.close()
        self.connect()

    def close(self):
        try:
            if self.conn:
                self.conn.close()
        except Exception:
            pass
        self.conn = None

    def _fq(self, table: str) -> str:
        return f"{q(self.schema)}.{q(table)}"

    def ensure_log_table(self):
        if LOG_TABLE in self._ready_tables:
            return
        t = self._fq(LOG_TABLE)
        self.conn.cursor().execute(f"""
IF OBJECT_ID(N'{t}', N'U') IS NULL
BEGIN
    CREATE TABLE {t} (
        LoadId          INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_{LOG_TABLE} PRIMARY KEY,
        SourceFile      NVARCHAR(500)  NULL,
        ReportType      NVARCHAR(50)   NULL,
        ReportTitle     NVARCHAR(255)  NULL,
        ReportDate      DATE           NULL,
        ReportStart     DATETIME2(0)   NULL,
        ReportEnd       DATETIME2(0)   NULL,
        ReportTimeZone  NVARCHAR(100)  NULL,
        GeneratedOn     DATE           NULL,
        FileModifiedAt  DATETIME2(0)   NULL,
        Criteria        NVARCHAR(MAX)  NULL,
        Status          NVARCHAR(20)   NOT NULL,
        RowCounts       NVARCHAR(1000) NULL,
        TotalRows       INT            NULL,
        ReplacedRows    INT            NULL,
        Warnings        NVARCHAR(MAX)  NULL,
        ErrorMessage    NVARCHAR(MAX)  NULL,
        LoadedBy        NVARCHAR(255)  NULL,
        LoadedAt        DATETIME2(0)   NOT NULL CONSTRAINT DF_{LOG_TABLE}_LoadedAt DEFAULT SYSDATETIME()
    );
    CREATE INDEX IX_{LOG_TABLE}_ReportDate ON {t} (ReportDate, ReportType);
END""")
        self.conn.commit()
        self._ready_tables.add(LOG_TABLE)

    def ensure_table(self, table: TableData):
        """Create the table if needed and add any columns the file has that the table lacks."""
        t = self._fq(table.name)
        cur = self.conn.cursor()
        if table.name not in self._ready_tables:
            col_sql = ",\n        ".join(f"{q(c)} {typ} NULL" for c, typ in table.columns.items())
            cur.execute(f"""
IF OBJECT_ID(N'{t}', N'U') IS NULL
BEGIN
    CREATE TABLE {t} (
        Id          BIGINT IDENTITY(1,1) NOT NULL CONSTRAINT PK_{table.name} PRIMARY KEY,
        LoadId      INT  NOT NULL,
        ReportStart DATETIME2(0) NOT NULL,
        ReportEnd   DATETIME2(0) NULL,
        {col_sql},
        SourceFile  NVARCHAR(500) NULL,
        LoadedAt    DATETIME2(0) NOT NULL CONSTRAINT DF_{table.name}_LoadedAt DEFAULT SYSDATETIME()
    );
    CREATE INDEX IX_{table.name}_ReportStart ON {t} (ReportStart, ReportEnd);
END""")
            self.conn.commit()
            self._ready_tables.add(table.name)

        existing = {r[0].lower() for r in cur.execute(
            "SELECT COLUMN_NAME FROM INFORMATION_SCHEMA.COLUMNS WHERE TABLE_SCHEMA = ? AND TABLE_NAME = ?",
            self.schema, table.name).fetchall()}
        for c, typ in table.columns.items():
            if c.lower() not in existing:
                log.warning("adding new column %s.%s %s", table.name, c, typ)
                cur.execute(f"ALTER TABLE {t} ADD {q(c)} {typ} NULL")
        self.conn.commit()

    def load_report(self, rep: ParsedReport, f: FileInfo) -> tuple[int, int]:
        """Replace this report date's rows in every table of the report. Returns (LoadId, replaced)."""
        self.ensure_log_table()
        for table in rep.tables.values():
            self.ensure_table(table)

        cur = self.conn.cursor()
        try:
            # A re-sent report for the same Start/End period replaces the earlier load.
            replaced = 0
            if rep.report_end is None:
                where, key = "ReportStart = ? AND ReportEnd IS NULL", [rep.report_start]
            else:
                where, key = "ReportStart = ? AND ReportEnd = ?", [rep.report_start, rep.report_end]
            for table in rep.tables.values():
                cur.execute(f"DELETE FROM {self._fq(table.name)} WHERE {where}", *key)
                replaced += max(cur.rowcount, 0)
            if replaced:
                log.info("%s: replacing %d existing rows for %s - %s", f.name, replaced,
                         rep.report_start, rep.report_end)

            counts = rep.row_counts()
            total = sum(counts.values())
            cur.execute(f"""
INSERT INTO {self._fq(LOG_TABLE)}
    (SourceFile, ReportType, ReportTitle, ReportDate, ReportStart, ReportEnd, ReportTimeZone,
     GeneratedOn, FileModifiedAt, Criteria, Status, RowCounts, TotalRows, ReplacedRows,
     Warnings, LoadedBy)
OUTPUT INSERTED.LoadId
VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)""",
                        f.name, rep.report_type, (rep.title or "")[:255], rep.report_date,
                        rep.report_start, rep.report_end, rep.timezone, rep.generated_on, f.mtime,
                        json.dumps({"criteria": rep.criteria, "filters": rep.filters}),
                        "LOADED" if total else "LOADED_EMPTY", json.dumps(counts), total, replaced,
                        "\n".join(rep.warnings) or None, f"{socket.gethostname()}:{os.getpid()}")
            load_id = cur.fetchone()[0]

            for table in rep.tables.values():
                if not table.rows:
                    continue
                cols = list(table.columns)
                lengths = [varchar_len(table.columns[c]) for c in cols]
                sql = (f"INSERT INTO {self._fq(table.name)} (LoadId, ReportStart, ReportEnd, SourceFile, "
                       f"{', '.join(q(c) for c in cols)}) VALUES ({', '.join('?' * (len(cols) + 4))})")
                params = []
                for row in table.rows:
                    vals = []
                    for c, n in zip(cols, lengths):
                        v = row.get(c)
                        vals.append(v[:n] if n and isinstance(v, str) else v)
                    params.append([load_id, rep.report_start, rep.report_end, f.name] + vals)
                cur.fast_executemany = True
                for i in range(0, len(params), 1000):
                    cur.executemany(sql, params[i:i + 1000])
            self.conn.commit()
            return load_id, replaced
        except Exception:
            try:
                self.conn.rollback()
            except Exception:
                pass
            raise

    def log_failure(self, file_name: str, rtype: str | None, rep: ParsedReport | None,
                    f: FileInfo | None, error: str):
        try:
            self.ensure_connected()
            self.ensure_log_table()
            self.conn.cursor().execute(f"""
INSERT INTO {self._fq(LOG_TABLE)}
    (SourceFile, ReportType, ReportTitle, ReportDate, FileModifiedAt, Status, Warnings,
     ErrorMessage, LoadedBy)
VALUES (?, ?, ?, ?, ?, 'FAILED', ?, ?, ?)""",
                                       file_name, rtype, rep.title[:255] if rep and rep.title else None,
                                       rep.report_date if rep else None, f.mtime if f else None,
                                       "\n".join(rep.warnings) if rep and rep.warnings else None,
                                       error, f"{socket.gethostname()}:{os.getpid()}")
            self.conn.commit()
        except Exception as exc:
            log.error("could not write failure to %s: %s", LOG_TABLE, exc)


# --------------------------------------------------------------------------------------
# E-mail
# --------------------------------------------------------------------------------------

def send_email(body):
    em = CONFIG["email"]
    smtp_server = em.get("smtp_server", "smtp.gmail.com")
    smtp_port = em.getint("smtp_port", 587)
    smtp_username = em["smtp_username"]
    smtp_password = em["smtp_password"]
    today = date.today()
    date_str = today.strftime('%m.%d.%y')
    message = MIMEMultipart()
    message['From'] = em.get("from_addr", smtp_username)
    message['To'] = em.get("to_addr", smtp_username)
    message['Subject'] = f"{em.get('subject', 'ScoreCard Python Script failed at')} {date_str}"
    message.attach(MIMEText(body, 'html'))
    with smtplib.SMTP(smtp_server, smtp_port, timeout=60) as smtp:
        smtp.starttls()
        smtp.login(smtp_username, smtp_password)
        smtp.send_message(message)

    print("Email sent successfully")


# --------------------------------------------------------------------------------------
# Run orchestration
# --------------------------------------------------------------------------------------

@dataclass
class FileResult:
    name: str
    report_type: str | None = None
    report_date: date | None = None
    status: str = "PENDING"
    rows: dict = field(default_factory=dict)
    warnings: list = field(default_factory=list)
    error: str | None = None


@dataclass
class RunSummary:
    target_day: date
    started: datetime = field(default_factory=datetime.now)
    files: list = field(default_factory=list)
    notes: list = field(default_factory=list)
    fatal: str | None = None

    @property
    def failed(self):
        return [f for f in self.files if f.status not in ("SUCCESS", "PARSED")]


def stage_files(store, paths, day: date, opts, summary: RunSummary, dry_run: bool) -> list[FileInfo]:
    """Move today's report files from the reports folder to landing. Returns files to process."""
    min_age = opts.getint("min_file_age_seconds", 120)
    now = datetime.now()
    todays = []
    try:
        listing = store.list_files(paths["reports_dir"])
    except (FileNotFoundError, NotADirectoryError) as exc:
        raise RuntimeError(f"reports folder '{paths['reports_dir']}' not found - check reports_dir "
                           f"in the [paths] section of config.ini") from exc
    for f in sorted(listing, key=lambda x: x.mtime):
        if identify_report_type(f.name) is None:
            log.info("ignoring %s - not a known Five9 report", f.name)
            continue
        if f.mtime.date() != day:
            log.info("ignoring %s - modified %s, not %s", f.name, f.mtime.date(), day)
            continue
        age = (now - f.mtime).total_seconds()
        if 0 <= age < min_age:
            summary.notes.append(f"{f.name} was modified {int(age)}s ago and may still be "
                                 f"uploading - left in reports folder")
            continue
        if f.size == 0:
            summary.notes.append(f"{f.name} is 0 bytes - left in reports folder")
            continue
        todays.append(f)

    log.info("%d report file(s) for %s found in %s", len(todays), day, paths["reports_dir"])
    if dry_run:
        return todays

    to_process = []
    for f in todays:
        try:
            moved = store.move(f, paths["landing_dir"])
            log.info("moved %s -> %s", f.path, moved.path)
            to_process.append(moved)
        except Exception as exc:
            log.exception("could not move %s to landing", f.name)
            summary.files.append(FileResult(f.name, identify_report_type(f.name), status="FAILED",
                                            error=f"could not move to landing folder: {exc}"))

    if opts.getboolean("retry_landing_files", True):
        staged = {f.path for f in to_process}
        for f in sorted(store.list_files(paths["landing_dir"]), key=lambda x: x.mtime):
            if f.path not in staged and identify_report_type(f.name):
                log.warning("%s was left in landing by an earlier run - retrying", f.name)
                summary.notes.append(f"{f.name} was left in landing by an earlier run (retry attempted)")
                to_process.append(f)
    return sorted(to_process, key=lambda x: x.mtime)


def process_file(store, db: Database | None, f: FileInfo, paths, summary: RunSummary,
                 dry_run: bool, csv_out: Path | None):
    res = FileResult(f.name, identify_report_type(f.name))
    summary.files.append(res)
    rep, local = None, None
    try:
        local = store.fetch(f)
        rep = parse_report(local, f.name)
        res.report_date, res.rows, res.warnings = rep.report_date, rep.row_counts(), rep.warnings
        log.info("%s: %s report for %s (%s) rows=%s", f.name, rep.report_type, rep.report_date,
                 rep.timezone, res.rows)
        if csv_out:
            write_csvs(rep, csv_out)
        if dry_run:
            res.status = "PARSED"
            return
        db.ensure_connected()
        load_id, _ = db.load_report(rep, f)
        log.info("%s: loaded, LoadId=%s", f.name, load_id)
        res.status = "LOADED_NOT_ARCHIVED"
        archived = store.move(f, paths["archive_dir"])
        log.info("%s: archived to %s", f.name, archived.path)
        res.status = "SUCCESS"
    except Exception as exc:
        tb = traceback.format_exc()
        log.error("%s: FAILED\n%s", f.name, tb)
        if res.status == "LOADED_NOT_ARCHIVED":
            res.error = (f"Data loaded but the file could not be moved to archive "
                         f"(it stays in landing and will be re-loaded next run): {exc}")
        else:
            res.status = "FAILED"
            res.error = f"{type(exc).__name__}: {exc}"
            if rep:
                res.warnings = rep.warnings
            if db is not None:
                db.log_failure(f.name, res.report_type, rep, f, tb)
    finally:
        try:
            store.release(local)
        except Exception:
            pass


def write_csvs(rep: ParsedReport, out_dir: Path):
    out_dir.mkdir(parents=True, exist_ok=True)
    stem = re.sub(r"[^\w.-]+", "_", Path(rep.source_file).stem)
    for t in rep.tables.values():
        with open(out_dir / f"{stem}__{t.name}.csv", "w", newline="", encoding="utf-8") as fh:
            w = csv.DictWriter(fh, fieldnames=["ReportStart", "ReportEnd"] + list(t.columns))
            w.writeheader()
            for row in t.rows:
                w.writerow({"ReportStart": rep.report_start, "ReportEnd": rep.report_end, **row})


def problems_for(summary: RunSummary, opts) -> list[str]:
    issues = []
    if summary.fatal:
        issues.append("The run stopped with an unexpected error (see below).")
    for f in summary.failed:
        issues.append(f"{f.name}: {f.status} - {f.error}")
    issues.extend(summary.notes)
    if not summary.fatal:
        if not summary.files and opts.getboolean("alert_on_no_files", True):
            issues.append(f"No Five9 report files were found for {summary.target_day}.")
        elif opts.getboolean("alert_on_missing_report", True):
            seen = {f.report_type for f in summary.files}
            for rtype, spec in REPORT_TYPES.items():
                if summary.files and rtype not in seen:
                    issues.append(f"No '{spec['title']}' file was received for {summary.target_day}.")
    if opts.getboolean("alert_on_warnings", True):
        for f in summary.files:
            if f.status in ("SUCCESS", "PARSED") and f.warnings:
                issues.append(f"{f.name}: loaded with {len(f.warnings)} warning(s)")
    return issues


def build_email_body(summary: RunSummary, issues: list[str]) -> str:
    e = html.escape
    rows = []
    for f in summary.files:
        detail = e(f.error or "")
        if f.warnings:
            detail += "<br><i>Warnings:</i><br>" + "<br>".join(e(w) for w in f.warnings)
        rows.append(
            f"<tr><td>{e(f.name)}</td><td>{e(f.report_type or '')}</td>"
            f"<td>{e(str(f.report_date or ''))}</td><td><b>{e(f.status)}</b></td>"
            f"<td>{e(', '.join(f'{k}: {v}' for k, v in f.rows.items()))}</td><td>{detail}</td></tr>")
    table = ("<table border='1' cellpadding='4' cellspacing='0' style='border-collapse:collapse'>"
             "<tr><th>File</th><th>Report</th><th>Report date</th><th>Status</th><th>Rows</th>"
             "<th>Details</th></tr>" + "".join(rows) + "</table>") if rows else "<p>No files processed.</p>"
    fatal = f"<h3>Error</h3><pre>{e(summary.fatal)}</pre>" if summary.fatal else ""
    return (f"<html><body style='font-family:Arial,sans-serif;font-size:13px'>"
            f"<h2>Five9 Customer Care report loader</h2>"
            f"<p>Host: {e(socket.gethostname())}<br>Started: {summary.started:%Y-%m-%d %H:%M:%S}"
            f"<br>Files for: {summary.target_day}</p>"
            f"<h3>Issues</h3><ul>{''.join(f'<li>{e(i)}</li>' for i in issues)}</ul>"
            f"<h3>Files</h3>{table}{fatal}</body></html>")


def notify(summary: RunSummary, opts, dry_run: bool):
    issues = problems_for(summary, opts)
    if not issues:
        log.info("run finished without problems - no e-mail sent")
        return
    for i in issues:
        log.warning("issue: %s", i)
    if dry_run:
        log.info("dry run - failure e-mail not sent")
        return
    try:
        send_email(build_email_body(summary, issues))
        log.info("failure e-mail sent")
    except Exception:
        log.exception("could not send failure e-mail")


# --------------------------------------------------------------------------------------
# Setup / entry point
# --------------------------------------------------------------------------------------

def load_config(path: Path) -> configparser.ConfigParser:
    cfg = configparser.ConfigParser(interpolation=None)  # passwords may contain '%'
    if not path.is_file():
        raise FileNotFoundError(f"config file not found: {path}")
    try:
        text = path.read_text(encoding="utf-8-sig")  # also accepts Notepad's "UTF-8 with BOM"
    except UnicodeDecodeError:
        text = path.read_text(encoding="cp1252")     # Notepad "ANSI" (e.g. a £ in a password)
    cfg.read_string(text, source=str(path))
    for section in ("paths", "source", "sftp", "database", "email", "options"):
        if not cfg.has_section(section):
            cfg.add_section(section)
    # Environment variables override secrets in the file, if set.
    for section, key, env in (("sftp", "password", "FIVE9_SFTP_PASSWORD"),
                              ("database", "password", "FIVE9_DB_PASSWORD"),
                              ("email", "smtp_password", "FIVE9_SMTP_PASSWORD")):
        if os.environ.get(env):
            cfg[section][key] = os.environ[env]
    return cfg


def setup_logging(log_dir: str, keep_days: int):
    log.setLevel(logging.INFO)
    fmt = logging.Formatter("%(asctime)s %(levelname)-7s %(message)s")
    console = logging.StreamHandler(sys.stdout)
    console.setFormatter(fmt)
    log.addHandler(console)
    for folder in (Path(log_dir), SCRIPT_DIR / "logs"):
        try:
            folder.mkdir(parents=True, exist_ok=True)
            fh = logging.FileHandler(folder / f"five9_loader_{date.today():%Y%m%d}.log", encoding="utf-8")
            fh.setFormatter(fmt)
            log.addHandler(fh)
            cutoff = time.time() - keep_days * 86400
            for old in folder.glob("five9_loader_*.log"):
                try:
                    if old.stat().st_mtime < cutoff:
                        old.unlink()
                except OSError:
                    pass
            return
        except OSError as exc:
            log.warning("cannot write logs to %s: %s", folder, exc)


@contextmanager
def single_instance(lock_path: Path):
    """Stop two overlapping runs (e.g. a slow run and the next scheduled start) from colliding."""
    lock_path.parent.mkdir(parents=True, exist_ok=True)
    if os.name == "nt":
        import msvcrt
        with open(lock_path, "a+") as fh:
            fh.seek(0)
            try:
                msvcrt.locking(fh.fileno(), msvcrt.LK_NBLCK, 1)
            except OSError:
                raise RuntimeError(f"another run is in progress (lock {lock_path})")
            try:
                yield
            finally:
                fh.seek(0)
                msvcrt.locking(fh.fileno(), msvcrt.LK_UNLCK, 1)
        return
    import fcntl
    with open(lock_path, "w") as fh:
        try:
            fcntl.flock(fh, fcntl.LOCK_EX | fcntl.LOCK_NB)
        except OSError:
            raise RuntimeError(f"another run is in progress (lock {lock_path})")
        yield


def main(argv=None) -> int:
    global CONFIG
    ap = argparse.ArgumentParser(description="Load Five9 Customer Care reports into SQL Server")
    ap.add_argument("--config", type=Path, default=DEFAULT_CONFIG)
    ap.add_argument("--date", type=lambda s: datetime.strptime(s, "%Y-%m-%d").date(),
                    help="load files modified on this date (YYYY-MM-DD) instead of today")
    ap.add_argument("--dry-run", action="store_true",
                    help="parse only: no database, no file moves, no e-mail")
    ap.add_argument("--file", type=Path, action="append",
                    help="with --dry-run: parse these local files instead of the reports folder")
    ap.add_argument("--csv-out", type=Path, help="write the parsed tables as CSV files here")
    args = ap.parse_args(argv)

    try:
        CONFIG = load_config(args.config)
    except Exception as exc:
        print(f"FATAL: {exc}", file=sys.stderr)
        return 2
    paths = {k: CONFIG["paths"].get(k, v) for k, v in (
        ("reports_dir", "/home/user/reports"), ("landing_dir", "/home/user/landing"),
        ("archive_dir", "/home/user/archive"), ("log_dir", "logs"), ("work_dir", "work"))}
    # Logs and temp files are always local; relative paths sit next to the script, because a
    # scheduled task starts in C:\Windows\System32.
    for key in ("log_dir", "work_dir"):
        paths[key] = str(SCRIPT_DIR / (paths[key].strip() or key.split("_")[0]))
    opts = CONFIG["options"]
    setup_logging(paths["log_dir"], opts.getint("keep_log_days", 30))

    # Default: files modified today (days_back = 0). Set days_back = 1 in the config to
    # load yesterday's files instead.
    summary = RunSummary(target_day=args.date or
                         date.today() - timedelta(days=opts.getint("days_back", 0)))
    log.info("==== Five9 loader started (files for %s%s) ====", summary.target_day,
             ", DRY RUN" if args.dry_run else "")

    if args.file:
        if not args.dry_run:
            ap.error("--file can only be used with --dry-run")
        store = LocalStore()
        for p in args.file:
            st = p.stat()
            process_file(store, None, FileInfo(p.name, str(p), datetime.fromtimestamp(st.st_mtime),
                                               st.st_size), paths, summary, True, args.csv_out)
        for r in summary.files:
            log.info("%s -> %s %s", r.name, r.status, r.error or "")
        return 1 if summary.failed else 0

    db = None
    try:
        with single_instance(Path(paths["work_dir"]) / "five9_loader.lock"):
            mode = CONFIG["source"].get("mode", "local").strip().lower()
            if mode == "sftp":
                store = SftpStore(CONFIG["sftp"], Path(paths["work_dir"]))
            elif mode == "local":
                store = LocalStore()
            else:
                raise RuntimeError(f"[source] mode must be 'local' or 'sftp', not '{mode}'")
            with store:
                if not args.dry_run:
                    for key in ("landing_dir", "archive_dir"):
                        store.ensure_dir(paths[key])
                files = stage_files(store, paths, summary.target_day, opts, summary, args.dry_run)
                if files and not args.dry_run:
                    db = Database(CONFIG["database"])
                    db.connect()
                for f in files:
                    process_file(store, db, f, paths, summary, args.dry_run, args.csv_out)
    except Exception:
        summary.fatal = traceback.format_exc()
        log.error("run aborted:\n%s", summary.fatal)
    finally:
        if db:
            db.close()
        notify(summary, opts, args.dry_run)
        ok = sum(1 for f in summary.files if f.status in ("SUCCESS", "PARSED"))
        log.info("==== finished: %d file(s) ok, %d failed ====", ok, len(summary.failed))

    return 1 if (summary.fatal or summary.failed) else 0


if __name__ == "__main__":
    sys.exit(main())
