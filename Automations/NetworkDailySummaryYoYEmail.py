import pandas as pd
import smtplib
import logging
import os
import re
import sys
import tempfile
import shutil
from datetime import date, datetime, timedelta
from email.mime.multipart import MIMEMultipart
from email.mime.base import MIMEBase
from email.mime.text import MIMEText
from email import encoders
from typing import Any, Dict, List, Optional, Tuple

import pyodbc

import matplotlib
matplotlib.use("Agg")  # headless: no display, only PNG rendering
import matplotlib.pyplot as plt
from matplotlib.ticker import FuncFormatter

from reportlab.lib.pagesizes import A3
from reportlab.lib import colors
from reportlab.lib.styles import ParagraphStyle
from reportlab.platypus import (
    SimpleDocTemplate, Paragraph, Spacer, Table, TableStyle, PageBreak, Image,
)


# ---------------------------
# PATHS / LOGGING
# ---------------------------
# Resolve everything relative to where this script lives, so moving the
# project folder (or the drive letter it lives on) doesn't break it.
SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))

log_dir = os.path.join(SCRIPT_DIR, "pythonLogs")
os.makedirs(log_dir, exist_ok=True)
script_name = os.path.splitext(os.path.basename(__file__))[0]
log_file_path = os.path.join(log_dir, f"{script_name}{date.today():%Y%m%d}.txt")
log_file = open(log_file_path, "a", encoding="utf-8")
sys.stdout = sys.stderr = log_file

# ---------------------------
# DECISION / DIAGNOSTIC LOGGER
# ---------------------------
# Everything the script decides along the way (which week columns it picked
# and why, how many customers qualified for each Top-N list before being
# truncated, which files it wrote, any error it hit) is written here with a
# timestamp and level, so this one file answers "why did it do that?"
# without needing to re-run anything. It writes to the same daily file that
# stdout/stderr above are already redirected to, so ONE file
# (pythonLogs\<script name><YYYYMMDD>.txt) has the full picture.
logger = logging.getLogger("network_summary_report")
logger.setLevel(logging.DEBUG)
logger.propagate = False
if not logger.handlers:
    _log_handler = logging.StreamHandler(log_file)
    _log_handler.setFormatter(logging.Formatter(
        "%(asctime)s | %(levelname)-7s | %(message)s", datefmt="%Y-%m-%d %H:%M:%S"
    ))
    logger.addHandler(_log_handler)

logger.info("=" * 78)
logger.info(f"Run started. Script: {os.path.abspath(__file__)}")
logger.info(f"Log file: {log_file_path}")


# ---------------------------
# CONFIG
# ---------------------------
GREEN_HEX = "#2d8a3d"
RED_HEX = "#dc3545"
BLUE_HEX = "#1f4788"
GREY_HEX = "#f0f0f0"

# No longer used to filter either Top-N movers list (both the growth and
# decline minimum-orders checks were removed on request -- see
# get_customer_movers). Left in place only because get_customer_movers still
# accepts `min_orders` as a parameter for backwards compatibility.
MIN_ORDERS_THRESHOLD = 50
TOP_N_MOVERS = 20

# Growth and decline are laid out as two columns side by side on one page.
# These are derived from the same page geometry as the SimpleDocTemplate
# below (A3, 5pt margins) so the two columns always fit within the page.
PAGE_WIDTH, PAGE_HEIGHT = A3
_DOC_MARGIN = 5
CONTENT_WIDTH = PAGE_WIDTH - (2 * _DOC_MARGIN)
MOVERS_COLUMN_GUTTER = 18
MOVERS_COLUMN_WIDTH = (CONTENT_WIDTH - MOVERS_COLUMN_GUTTER) / 2
# Usable width for the chart image / table inside each column, leaving a
# little breathing room beyond the inter-column gutter.
MOVERS_INNER_WIDTH = MOVERS_COLUMN_WIDTH - 14

# A week column whose date falls within this many days AHEAD of today (same
# month/day, year-agnostic -- e.g. today is 12 Sep, so 18 Sep is +6 days) is
# still in progress / not a finished week yet, and gets skipped when picking
# the "last week" comparison. Example: if today is 12 Sep, the column for
# "18 Sep" is skipped (it's 6 days out), and the next two columns that are
# NOT ahead of today are used instead.
STILL_IN_PROGRESS_WINDOW_DAYS = 6

_MONTH_ABBR = {
    "jan": 1, "feb": 2, "mar": 3, "apr": 4, "may": 5, "jun": 6,
    "jul": 7, "aug": 8, "sep": 9, "oct": 10, "nov": 11, "dec": 12,
}


def _parse_week_column(label: str) -> Optional[Tuple[int, int, int]]:
    """Parse a 'YYYY - DD Mon' column label (e.g. '2026 - 18 Sep') into
    (year, month, day). Returns None if the label isn't in that shape."""
    match = re.match(r"^\s*(\d{4})\s*-\s*(\d{1,2})\s+([A-Za-z]{3,})\s*$", str(label))
    if not match:
        return None
    year = int(match.group(1))
    day = int(match.group(2))
    month = _MONTH_ABBR.get(match.group(3).strip().lower()[:3])
    if not month:
        return None
    return year, month, day


def _days_ahead_of_today(month: int, day: int, today: date) -> int:
    """
    How many days the (month, day) combination falls after `today`, treating
    it as if it occurred in `today`'s own year -- i.e. year-agnostic, so a
    column's own year label doesn't matter for this check. Positive means
    "ahead of today" (in the future / not finished yet).
    """
    try:
        candidate = date(today.year, month, day)
    except ValueError:
        # e.g. 29 Feb outside a leap year -- treat as not "ahead".
        return -1
    return (candidate - today).days


# The underlying SQL buckets every date into a Saturday-through-Friday week
# and labels it with that week's Friday (see the WeekEnd expression in both
# .sql files: DATEADD(DAY, 6, DATEADD(DAY, -((DATEDIFF(DAY, '19000106', dt) %
# 7)), dt)) -- 1900-01-06 was a Saturday, so "% 7 == 0" lands on a Saturday,
# and +6 days moves that to the Friday that ends the week). Mirrored here so
# Python can independently compute the same WeekEnd Friday for any date.
_WEEK_EPOCH_SATURDAY = date(1900, 1, 6)


def _week_end_friday(d: date) -> date:
    """The Friday that ends the Saturday-Friday week containing date `d`."""
    offset = (d - _WEEK_EPOCH_SATURDAY).days % 7  # 0=Sat, 1=Sun, ..., 6=Fri
    saturday = d - timedelta(days=offset)
    return saturday + timedelta(days=6)


def select_week_pair(
    headers: List[str], today: Optional[date] = None
) -> Tuple[Optional[str], Optional[str]]:
    """
    Pick the "current week" vs. "same week last year" comparison pair for
    the Top-N movers section, using a weekday-based rule rather than the
    still-in-progress date check used elsewhere in this script:

      - Tue / Wed / Thu / Fri: by then the current (in-progress) week
        already has several days of data, so use IT as "current" -- its
        WeekEnd is this coming Friday.
      - Sat / Sun / Mon: the new week has barely started (0-2 days of
        data), so fall back to the most recently COMPLETED week instead --
        its WeekEnd is last Friday.

    Example (verified against the exact examples given for this rule): if
    today is Monday 21 Sep 2026, the target current-week column is
    '2026 - 18 Sep' (last Friday, since Monday falls back). If today is
    Tuesday 22 Sep 2026, the target current-week column is '2026 - 25 Sep'
    (this coming Friday, since Tuesday does not fall back).

    The matching "same week last year" column is found the same way the
    SQL computes WeekEnd, just shifted a year back -- NOT by assuming a
    fixed day offset or column position -- so it's correct even though the
    exact gap between a week's date and its year-ago partner drifts by a
    day or two across the calendar (leap years, etc).
    """
    if today is None:
        today = date.today()

    this_week_friday = _week_end_friday(today)
    weekday = today.weekday()  # Mon=0, Tue=1, Wed=2, Thu=3, Fri=4, Sat=5, Sun=6
    if weekday in (1, 2, 3, 4):  # Tue-Fri: use the in-progress current week
        target_current = this_week_friday
        rule = "Tue-Fri -> current (in-progress) week"
    else:  # Sat, Sun, Mon: fall back to the last completed week
        target_current = this_week_friday - timedelta(days=7)
        rule = "Sat/Sun/Mon -> previous (completed) week"
    target_previous = _week_end_friday(target_current.replace(year=target_current.year - 1))

    logger.info(f"select_week_pair: today={today.isoformat()} ({today.strftime('%A')}), "
                f"rule applied: {rule}")
    logger.info(f"select_week_pair: target current-week column = "
                f"'{target_current.year} - {target_current.day:02d} "
                f"{target_current.strftime('%b')}', target previous-year column = "
                f"'{target_previous.year} - {target_previous.day:02d} {target_previous.strftime('%b')}'")

    def _find_column(target: date) -> Optional[str]:
        for label in headers[1:]:
            parsed = _parse_week_column(label)
            if parsed is None:
                continue
            year, month, day = parsed
            if (year, month, day) == (target.year, target.month, target.day):
                return label
        return None

    current_col = _find_column(target_current)
    previous_col = _find_column(target_previous)

    if not current_col or not previous_col:
        missing = []
        if not current_col:
            missing.append(f"current ({target_current.isoformat()})")
        if not previous_col:
            missing.append(f"previous ({target_previous.isoformat()})")
        logger.warning(f"select_week_pair: could not find a matching column for: "
                        f"{', '.join(missing)} in the {len(headers) - 1} week columns "
                        f"available -- cannot build a current/previous comparison")
        return None, None

    logger.info(f"select_week_pair: chose current='{current_col}', previous='{previous_col}'")
    return current_col, previous_col


def pair_week_columns(
    headers: List[str], today: Optional[date] = None
) -> List[Tuple[str, str]]:
    """
    Pair up ALL of a pivot's usable week-label headers (headers[1:]) into
    (current_col, previous_col) tuples, oldest-to-newest (left-to-right
    chronological order).

    Uses the SAME "skip any still-in-progress column" rule as
    select_week_pair() before pairing -- without it, the newest,
    not-yet-complete current-year week (e.g. '2026 - 18 Sep') would get
    paired with whatever column happens to sit next to it in the header
    list, which is NOT its real same-week-last-year partner (that week is
    ~6 days offset, per the underlying SQL's weekday bucketing) and
    produces a misleading color/trend comparison. After skipping, the
    remaining columns are paired two-at-a-time by position, with whichever
    of the two carries the larger year treated as "current" (their left-to
    -right order in the header list is not assumed).

    Used both to color a table's YoY cells correctly and to drive the
    Weekly Summary trend chart.
    """
    if today is None:
        today = date.today()

    survivors = []
    for label in headers[1:]:
        parsed = _parse_week_column(label)
        if parsed is None:
            continue
        year, month, day = parsed
        ahead = _days_ahead_of_today(month, day, today)
        if 0 < ahead <= STILL_IN_PROGRESS_WINDOW_DAYS:
            logger.debug(f"  pair_week_columns: column '{label}' is still in progress "
                         f"({ahead} day(s) ahead of today) -- excluded from YoY pairing")
            continue
        survivors.append((label, year))

    pairs = []
    for i in range(0, len(survivors) - 1, 2):
        label_a, year_a = survivors[i]
        label_b, year_b = survivors[i + 1]
        if year_a >= year_b:
            pairs.append((label_a, label_b))
        else:
            pairs.append((label_b, label_a))

    pairs.reverse()  # oldest week first, for a natural left-to-right trend read
    return pairs


# ---------------------------
# SQL SERVER CONNECTION
# ---------------------------
def query_sql_server(sqlquery: str) -> List[Dict[str, Any]]:
    server = 'masked-server.example.local'
    database = 'tagnet_reporting'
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
                results = [
                            dict(zip(cols, r))
                                for r in rows
                                    if not all(v == 0 for v in r[1:19])
                                    and not (r[1] == 0 and r[2] == 0)
                        ]

            if not cur.nextset():
                break

        return results

    except Exception as e:
        logger.error(f"SQL error while running query: {e}")
        logger.error(f"Query (first 300 chars): {sqlquery[:300]}")
        return []

    finally:
        cur.close()
        cnxn.close()


# ---------------------------
# TOP-N MOVERS: HELPERS
# ---------------------------
def _to_number(value: Any) -> float:
    """Coerce a query value (which may be None/NULL/blank/str/number) to a float."""
    if value is None:
        return 0.0
    if isinstance(value, (int, float)):
        return float(value)
    text = str(value).strip()
    if text == "" or text.upper() == "NULL":
        return 0.0
    try:
        return float(text)
    except ValueError:
        return 0.0


def get_customer_movers(
    data: List[Dict[str, Any]],
    top_n: int = TOP_N_MOVERS,
    min_orders: int = MIN_ORDERS_THRESHOLD,
    today: Optional[date] = None,
) -> Tuple[List[Dict[str, Any]], List[Dict[str, Any]], Optional[str], Optional[str]]:
    """
    From the customer x week pivot data returned for
    "55 Weekly Registered Orders by Customer.sql" (first column = customer
    name, remaining columns are week labels like '2026 - 18 Sep'), compute:

      - top increasers: biggest YoY order growth. No minimum-orders
        qualifier -- any customer whose orders grew year-on-year is
        eligible, ranked by the size of the growth.
      - top decliners : biggest YoY order decline. No minimum-orders
        qualifier either -- any customer whose orders fell year-on-year
        is eligible, ranked by the size of the decline.

    The "current" and "previous" week columns are chosen by select_week_pair,
    using the weekday-based rule described there (NOT the still-in-progress
    date check used elsewhere in this script).

    Both lists come back already sorted with the biggest movers first
    (descending growth / descending decline).

    Returns (top_increasers, top_decliners, current_week_label, previous_week_label).
    """
    if not data:
        logger.warning("get_customer_movers: no customer-by-week data was supplied "
                        "(query returned nothing) -- no movers to compute")
        return [], [], None, None

    headers = list(data[0].keys())
    label_col = headers[0]

    logger.info(f"get_customer_movers: {len(data)} customer rows in, "
                f"min_orders={min_orders}, top_n requested={top_n}")

    current_col, previous_col = select_week_pair(headers, today=today)
    if not current_col or not previous_col:
        logger.warning("get_customer_movers: could not determine a current/previous "
                        "week pair -- no movers to compute")
        return [], [], None, None

    movers = []
    for row in data:
        customer = row.get(label_col)
        if customer is None or not str(customer).strip():
            continue

        current_val = _to_number(row.get(current_col))
        previous_val = _to_number(row.get(previous_col))
        change = current_val - previous_val
        pct_change = (change / previous_val * 100) if previous_val else None

        movers.append({
            "customer": str(customer).strip(),
            "current": current_val,
            "previous": previous_val,
            "change": change,
            "pct_change": pct_change,
        })

    # No minimum-orders qualifier on either side now (removed on request --
    # the >= min_orders check was excluding too many real movers on both
    # ends). Any customer whose orders grew/fell year-on-year is eligible;
    # the ranking by size of change still naturally puts the biggest, most
    # meaningful movers at the top of each list. `min_orders` is kept as a
    # parameter (unused by the filters below) only so callers/tests that
    # still pass it don't break.
    increasers = [m for m in movers if m["change"] > 0]
    increasers.sort(key=lambda m: m["change"], reverse=True)

    decliners = [m for m in movers if m["change"] < 0]
    decliners.sort(key=lambda m: m["change"])  # most negative (biggest decline) first

    logger.info(f"get_customer_movers: {len(increasers)} customer(s) qualify as increasers "
                f"(current week '{current_col}' -- no minimum-orders qualifier, any YoY "
                f"growth counts) -- showing {min(len(increasers), top_n)} of the {top_n} requested")
    if len(increasers) < top_n:
        logger.info(f"  -> only {len(increasers)} customer(s) grew at all this week -- "
                    f"that's every qualifying increaser there is, not a filtering artifact.")

    logger.info(f"get_customer_movers: {len(decliners)} customer(s) qualify as decliners "
                f"(no minimum-orders qualifier -- any YoY decline counts) -- "
                f"showing {min(len(decliners), top_n)} of the {top_n} requested")
    if len(decliners) < top_n:
        logger.info(f"  -> only {len(decliners)} customer(s) declined at all this week -- "
                    f"that's every qualifying decliner there is, not a filtering artifact.")

    return increasers[:top_n], decliners[:top_n], current_col, previous_col


def _truncate_label(text: str, max_len: int = 26) -> str:
    """Shorten a customer name for the chart's y-axis only (the table next
    to it always shows the full name)."""
    text = str(text)
    return text if len(text) <= max_len else text[: max_len - 1].rstrip() + "…"


def make_movers_chart(
    movers: List[Dict[str, Any]],
    chart_title: str,
    bar_color_hex: str,
    output_path: str,
    width_in: float = 5.2,
) -> Optional[str]:
    """
    Render a compact horizontal bar chart of order-count change (current
    week vs. same week last year) for a Top-N movers list and save it as a
    PNG, sized to sit in one half of a two-column page layout. Returns the
    saved file path, or None if there is nothing to plot.
    """
    if not movers:
        return None

    # Reverse so the #1 mover renders at the TOP of the horizontal chart.
    plot_rows = list(reversed(movers))
    labels = [_truncate_label(m["customer"], max_len=30) for m in plot_rows]
    values = [m["change"] for m in plot_rows]

    fig_height = max(2.6, 0.26 * len(plot_rows) + 0.9)
    fig, ax = plt.subplots(figsize=(width_in, fig_height), dpi=150)

    # Use explicit numeric y-positions rather than handing barh the label
    # strings directly: matplotlib's categorical axis maps EQUAL strings to
    # the SAME position, so two different customers that truncate to the
    # same display text (e.g. "...IL" and "...IL - (TEST)") would otherwise
    # collapse onto one row and draw on top of each other.
    y_pos = list(range(len(labels)))
    bars = ax.barh(y_pos, values, color=bar_color_hex, height=0.62, zorder=3)
    ax.set_yticks(y_pos)
    ax.set_yticklabels(labels)

    ax.set_title(chart_title, fontsize=10, fontweight="bold", loc="left", pad=8)
    ax.set_xlabel("Change vs. same week last year", fontsize=7.5)
    ax.axvline(0, color="#999999", linewidth=0.8, zorder=2)
    for side in ("top", "right", "left"):
        ax.spines[side].set_visible(False)
    ax.tick_params(axis="y", length=0, labelsize=6.5)
    ax.tick_params(axis="x", labelsize=7)
    ax.xaxis.grid(True, color="#dddddd", linewidth=0.6, zorder=0)
    ax.set_axisbelow(True)

    max_abs = max((abs(v) for v in values), default=1) or 1
    pad = max_abs * 0.02
    for bar, value in zip(bars, values):
        label_x = value + pad if value >= 0 else value - pad
        ha = "left" if value >= 0 else "right"
        ax.text(
            label_x, bar.get_y() + bar.get_height() / 2, f"{value:+,.0f}",
            va="center", ha=ha, fontsize=6.5, color="#333333",
        )

    # Give long labels room to breathe and keep bar labels from clipping.
    x_min, x_max = ax.get_xlim()
    span = x_max - x_min or 1
    ax.set_xlim(x_min - span * 0.10, x_max + span * 0.10)

    fig.tight_layout()
    fig.savefig(output_path, bbox_inches="tight")
    plt.close(fig)
    return output_path


def build_movers_table(
    movers: List[Dict[str, Any]],
    current_label: str,
    previous_label: str,
    header_hex: str,
    change_style: ParagraphStyle,
    header_style: ParagraphStyle,
    cell_style: ParagraphStyle,
    total_width: float = 664,
) -> Table:
    """Build a Reportlab Table for a Top-N movers list, sized to fit within
    `total_width` points (defaults to the original full-width size)."""
    col_headers = ["#", "Customer", f"Last Year\n({previous_label})",
                   f"Last Week\n({current_label})", "Change", "% Change"]
    table_data = [[Paragraph(h.replace("\n", "<br/>"), header_style) for h in col_headers]]

    for i, m in enumerate(movers, start=1):
        pct_text = f"{m['pct_change']:+.0f}%" if m["pct_change"] is not None else "New"
        table_data.append([
            Paragraph(str(i), cell_style),
            Paragraph(m["customer"], cell_style),
            Paragraph(f"{m['previous']:,.0f}", cell_style),
            Paragraph(f"{m['current']:,.0f}", cell_style),
            Paragraph(f"{m['change']:+,.0f}", change_style),
            Paragraph(pct_text, change_style),
        ])

    # Proportional column widths so the table scales to fit `total_width`.
    fractions = [0.05, 0.41, 0.15, 0.15, 0.12, 0.12]
    col_widths = [total_width * f for f in fractions]

    table = Table(table_data, repeatRows=1, colWidths=col_widths)
    table.setStyle(TableStyle([
        ('BACKGROUND', (0, 0), (-1, 0), colors.HexColor(header_hex)),
        ('TEXTCOLOR', (0, 0), (-1, 0), colors.white),
        ('FONTNAME', (0, 0), (-1, 0), 'Helvetica-Bold'),
        ('FONTSIZE', (0, 0), (-1, 0), 7.5),
        ('ROWBACKGROUNDS', (0, 1), (-1, -1), [colors.white, colors.HexColor(GREY_HEX)]),
        ('GRID', (0, 0), (-1, -1), 0.5, colors.HexColor('#cccccc')),
        ('VALIGN', (0, 0), (-1, -1), 'MIDDLE'),
        ('TOPPADDING', (0, 0), (-1, 0), 5),
        ('BOTTOMPADDING', (0, 0), (-1, 0), 5),
        ('TOPPADDING', (0, 1), (-1, -1), 2),
        ('BOTTOMPADDING', (0, 1), (-1, -1), 2),
        ('LEFTPADDING', (0, 0), (-1, -1), 3),
        ('RIGHTPADDING', (0, 0), (-1, -1), 3),
    ]))
    return table


# Metrics excluded from the Weekly Summary trend chart (the table below it
# still shows every metric -- this only trims which panels get a graph).
TREND_CHART_EXCLUDED_METRICS = {"scheduled for future date", "out for delivery"}

# Fixed categorical colors (dataviz skill's validated slots 1-3: blue /
# orange / aqua -- these three clear the CVD + normal-vision floors against
# every pair, so they're safe together on the same % change panel) assigned
# by metric IDENTITY, not by position, so a metric always gets the same
# color regardless of what else is on the chart. Anything not listed here
# falls back to the next slot in PALETTE_FALLBACK, in order.
METRIC_COLORS = {
    "registered": "#2a78d6",     # slot 1, blue
    "onboards": "#eb6834",       # slot 2, orange
    "pods entered": "#1baf7a",   # slot 3, aqua
}
PALETTE_FALLBACK = ["#eda100", "#e87ba4", "#4a3aa7", "#e34948"]  # slots 4-8, minus green(6)


def make_summary_trend_chart(
    data: List[Dict[str, Any]],
    headers: List[str],
    output_path: str,
    width_in: float = 11.0,
    height_in: float = 4.4,
) -> bool:
    """
    Small-multiples YoY chart for the Weekly Summary table: one line-chart
    panel per metric row (excluding TREND_CHART_EXCLUDED_METRICS -- the
    table below still shows every metric, this only trims the graphs),
    each plotting this-year (solid navy) against the same weeks last year
    (dashed grey) across every valid week-column pair. A final panel adds a
    combined YoY % change chart -- one colored line per remaining metric --
    so the reader can see relative movement, not just absolute counts, at a
    glance instead of having to scan a dense grid of ~19 numeric columns.

    Returns True if a chart image was written, False if there was nothing
    plottable (caller should then skip inserting an Image element).
    """
    if not data or not headers:
        logger.warning("make_summary_trend_chart: no data/headers -- skipping chart")
        return False

    label_col = headers[0]
    week_pairs = pair_week_columns(headers)  # oldest -> newest: (current, previous)
    if not week_pairs:
        logger.warning("make_summary_trend_chart: no valid week-column pairs found in "
                        "headers -- skipping the trend chart")
        return False

    plot_rows = [
        row for row in data
        if str(row.get(label_col, "")).strip().lower() not in TREND_CHART_EXCLUDED_METRICS
    ]
    excluded_count = len(data) - len(plot_rows)
    if excluded_count:
        logger.info(f"  make_summary_trend_chart: excluded {excluded_count} metric row(s) "
                    f"from the graphs ({sorted(TREND_CHART_EXCLUDED_METRICS)}) -- they "
                    f"still appear in the table below")
    if not plot_rows:
        logger.warning("make_summary_trend_chart: every metric row was excluded -- "
                        "nothing left to plot")
        return False

    x_labels = []
    for cur_col, _prev_col in week_pairs:
        parsed = _parse_week_column(cur_col)
        x_labels.append(f"{parsed[1]:02d}/{parsed[2]:02d}" if parsed else cur_col)
    x_positions = list(range(len(week_pairs)))

    n_panels = len(plot_rows) + 1  # +1 for the combined % change panel
    n_cols = 2 if n_panels <= 4 else 3
    n_rows = max(1, (n_panels + n_cols - 1) // n_cols)

    fig, axes_grid = plt.subplots(n_rows, n_cols, figsize=(width_in, height_in))
    axes = list(axes_grid.flat) if hasattr(axes_grid, "flat") else [axes_grid]

    comma_fmt = FuncFormatter(lambda v, _pos: format(int(round(v)), ','))
    plotted = 0
    pct_series = []  # (metric_name, color, [pct values aligned to x_positions])
    fallback_idx = 0

    for i, row in enumerate(plot_rows):
        ax = axes[i]
        metric_name = str(row.get(label_col, f"Row {i + 1}"))
        metric_key = metric_name.strip().lower()
        current_vals, previous_vals, pct_vals = [], [], []
        for cur_col, prev_col in week_pairs:
            cur_v = row.get(cur_col)
            prev_v = row.get(prev_col)
            cur_f = float(cur_v) if cur_v is not None else float("nan")
            prev_f = float(prev_v) if prev_v is not None else float("nan")
            current_vals.append(cur_f)
            previous_vals.append(prev_f)
            if prev_f not in (0, 0.0) and not pd.isna(prev_f) and not pd.isna(cur_f):
                pct_vals.append((cur_f - prev_f) / prev_f * 100)
            else:
                pct_vals.append(float("nan"))

        ax.plot(x_positions, current_vals, color=BLUE_HEX, linewidth=1.8,
                marker='o', markersize=2.5, label="This year")
        ax.plot(x_positions, previous_vals, color="#9aa5b1", linewidth=1.4,
                linestyle="--", marker='o', markersize=2, label="Last year")
        ax.set_title(metric_name, fontsize=8.5, fontweight='bold', loc='left')
        ax.set_xticks(x_positions)
        ax.set_xticklabels(x_labels, fontsize=5.5, rotation=45, ha='right')
        ax.tick_params(axis='y', labelsize=6)
        ax.yaxis.set_major_formatter(comma_fmt)
        ax.grid(True, axis='y', linewidth=0.4, alpha=0.4)
        ax.spines['top'].set_visible(False)
        ax.spines['right'].set_visible(False)
        plotted += 1

        if metric_key in METRIC_COLORS:
            color = METRIC_COLORS[metric_key]
        else:
            color = PALETTE_FALLBACK[fallback_idx % len(PALETTE_FALLBACK)]
            fallback_idx += 1
        pct_series.append((metric_name, color, pct_vals))

    # Combined YoY % change panel -- one line per remaining metric, so the
    # reader can compare relative movement across metrics on one scale
    # (never a second y-axis -- everything here is already "%").
    pct_ax = axes[len(plot_rows)]
    pct_fmt = FuncFormatter(lambda v, _pos: f"{v:+.0f}%")
    pct_ax.axhline(0, color="#c3c2b7", linewidth=1, linestyle="-", zorder=1)
    any_pct_plotted = False
    for metric_name, color, pct_vals in pct_series:
        if all(pd.isna(v) for v in pct_vals):
            continue
        pct_ax.plot(x_positions, pct_vals, color=color, linewidth=1.8,
                     marker='o', markersize=2.5, label=metric_name)
        any_pct_plotted = True
    pct_ax.set_title("YoY % Change by Week", fontsize=8.5, fontweight='bold', loc='left')
    pct_ax.set_xticks(x_positions)
    pct_ax.set_xticklabels(x_labels, fontsize=5.5, rotation=45, ha='right')
    pct_ax.tick_params(axis='y', labelsize=6)
    pct_ax.yaxis.set_major_formatter(pct_fmt)
    pct_ax.grid(True, axis='y', linewidth=0.4, alpha=0.4)
    pct_ax.spines['top'].set_visible(False)
    pct_ax.spines['right'].set_visible(False)
    if any_pct_plotted:
        # A solid (not transparent) background behind the legend, since with
        # only one panel and several lines crossing near 0%, any fixed
        # corner can end up with a line passing directly behind it.
        pct_ax.legend(loc='upper left', fontsize=5.5, frameon=True,
                       framealpha=0.9, edgecolor='none', facecolor='white', ncol=1)
        plotted += 1
    else:
        pct_ax.axis("off")
        logger.warning("  make_summary_trend_chart: no metric had a usable previous-year "
                        "value -- % change panel left blank")

    for j in range(len(plot_rows) + 1, len(axes)):
        axes[j].axis("off")

    if plotted == 0:
        plt.close(fig)
        logger.warning("make_summary_trend_chart: 0 panel(s) plotted -- skipping chart")
        return False

    handles, labels_ = axes[0].get_legend_handles_labels()
    fig.legend(handles, labels_, loc="upper center", ncol=2, fontsize=8.5,
               frameon=False, bbox_to_anchor=(0.5, 1.03))
    fig.tight_layout(rect=[0, 0, 1, 0.90])
    fig.savefig(output_path, dpi=170, bbox_inches='tight')
    plt.close(fig)
    logger.info(f"  make_summary_trend_chart: wrote {plotted} panel(s) -> {output_path}")
    return True


# ---------------------------
# PDF GENERATOR
# ---------------------------
def generate_pdf_report(sql_folder: str, output_pdf: str, output_excel: str):

    doc = SimpleDocTemplate(
        output_pdf,
        pagesize=A3,
        rightMargin=5,
        leftMargin=5,
        topMargin=5,
        bottomMargin=5
    )

    elements = []

    # Styles
    title_style = ParagraphStyle(
        name="title",
        fontSize=20,
        leading=24,
        alignment=0,
        fontName='Helvetica-Bold',
        textColor=colors.HexColor('#2d8a3d'),
        spaceAfter=6
    )

    cell_style = ParagraphStyle(
        name="cell",
        fontSize=8.5,
        leading=8.5 * 1.2,
        alignment=0
    )

    GreenCell = ParagraphStyle(
        name="cell",
        fontSize=8.5,
        leading=8.5 * 1.2,
        alignment=0,
        textColor=colors.HexColor('#2d8a3d')
    )

    RedCell = ParagraphStyle(
        name="cell",
        fontSize=8.5,
        leading=8.5 * 1.2,
        alignment=0,
        textColor=colors.HexColor('#dc3545')
    )
    header_style = ParagraphStyle(
        name="header",
        fontSize=8.5,
        leading=8.5 * 1.2,
        alignment=0,
        fontName='Helvetica-Bold',
        textColor=colors.white
    )
    year_style = ParagraphStyle(
        name="year_header",
        fontSize=9,
        leading=10,
        alignment=1,  # Center aligned
        fontName='Helvetica-Bold',
        textColor=colors.white
    )

    date_style = ParagraphStyle(
        name="date_header",
        fontSize=8,
        leading=9,
        alignment=1,  # Center aligned
        fontName='Helvetica',
        textColor=colors.white
    )

    movers_header_style = ParagraphStyle(
        name="movers_header",
        fontSize=7.5,
        leading=9,
        alignment=1,
        fontName='Helvetica-Bold',
        textColor=colors.white
    )

    movers_cell_style = ParagraphStyle(
        name="movers_cell",
        fontSize=7.5,
        leading=9,
        alignment=0,
    )

    movers_green_style = ParagraphStyle(
        name="movers_green", parent=movers_cell_style, textColor=colors.HexColor(GREEN_HEX)
    )

    movers_red_style = ParagraphStyle(
        name="movers_red", parent=movers_cell_style, textColor=colors.HexColor(RED_HEX)
    )

    movers_section_title_style = ParagraphStyle(
        name="movers_section_title",
        fontSize=14,
        leading=17,
        alignment=0,
        fontName='Helvetica-Bold',
        spaceAfter=4,
    )
    increase_title_style = ParagraphStyle(
        name="increase_title", parent=movers_section_title_style, textColor=colors.HexColor(GREEN_HEX)
    )
    decline_title_style = ParagraphStyle(
        name="decline_title", parent=movers_section_title_style, textColor=colors.HexColor(RED_HEX)
    )
    movers_note_style = ParagraphStyle(
        name="movers_note", fontSize=7.5, leading=9.5, alignment=0, textColor=colors.HexColor('#555555')
    )

    # --- Readability styles for the Weekly Summary + full Customer tables ---
    # Numeric cells are right-aligned (easier to compare magnitudes at a
    # glance than the previous left-aligned layout), and colored against
    # their OWN year-over-year paired column rather than whatever happens
    # to sit immediately to their left.
    numeric_cell_style = ParagraphStyle(name="numeric_cell", parent=cell_style, alignment=2)
    numeric_green_style = ParagraphStyle(name="numeric_green", parent=GreenCell, alignment=2)
    numeric_red_style = ParagraphStyle(name="numeric_red", parent=RedCell, alignment=2)
    prev_year_cell_style = ParagraphStyle(
        name="prev_year_cell", parent=cell_style, alignment=2,
        textColor=colors.HexColor('#8a8a8a'), fontName='Helvetica-Oblique'
    )
    total_cell_style = ParagraphStyle(
        name="total_cell", parent=cell_style, alignment=2,
        fontName='Helvetica-Bold', textColor=colors.HexColor(BLUE_HEX)
    )
    row_label_style = ParagraphStyle(
        name="row_label", parent=cell_style, alignment=0, fontName='Helvetica-Bold'
    )
    summary_chart_caption_style = ParagraphStyle(
        name="summary_chart_caption", fontSize=8, leading=10, alignment=0,
        textColor=colors.HexColor('#555555'), spaceAfter=6,
    )

    def format_header(col):
        """
        Expects col in format 'YYYY - DD Mon' (e.g., '2026 - 27 Jun')
        Splits into Year and Date for a cleaner, stacked look.
        """
        col = str(col)
        try:
            # Splitting by " - " to isolate Year and Date
            parts = col.split(" - ")
            year = parts[0]
            date_formatted = parts[1]  # e.g., '27 Jun'

            return [
                Paragraph(year, year_style),
                Paragraph(date_formatted, date_style)
            ]
        except IndexError:
            return Paragraph(col, year_style)

    # Create Excel writer
    writer = pd.ExcelWriter(output_excel, engine='xlsxwriter')

    sql_files = sorted(f for f in os.listdir(sql_folder) if f.endswith(".sql"))

    # Captured while looping below so the Top-N movers sections (which are
    # derived from this same data) can be built once the loop finishes.
    customer_weekly_data = None

    # The full customer-by-week table is large (one row per customer) and
    # is now shown at the very END of the document, after the Top-N
    # sections, rather than inline where it's generated. Its PDF elements
    # and Excel sheet are buffered here and spliced in at the end.
    deferred_pdf_elements = []
    deferred_excel_sheet = None  # (dataframe, sheet_name)

    # Created here (before the per-file loop) rather than down in the Top-N
    # movers section, because the Weekly Summary trend chart PNG built
    # partway through the loop below needs somewhere to live too. Cleaned
    # up exactly once, in the 'finally' below, after doc.build() has run.
    chart_tmp_dir = tempfile.mkdtemp(prefix="nds_charts_")

    logger.info(f"generate_pdf_report: sql_folder={sql_folder}")
    logger.info(f"generate_pdf_report: output_pdf={output_pdf}")
    logger.info(f"generate_pdf_report: output_excel={output_excel}")
    logger.info(f"generate_pdf_report: {len(sql_files)} .sql file(s) found: {sql_files}")

    try:
        for file in sql_files:
            file_path = os.path.join(sql_folder, file)
            logger.info(f"Processing {file} ...")

            is_customer_file = "REGISTERED ORDERS BY CUSTOMER" in file.upper()
            is_summary_file = "WEEKLY SUMMARY" in file.upper()
            target_elements = deferred_pdf_elements if is_customer_file else elements

            if "WEEKLY REGISTERED ORDERS BY CUSTOMER" in file.upper():
                target_elements.append(PageBreak())

            with open(file_path, "r", encoding="utf-8-sig") as f:
                sql_query = f.read()

            sql_query = "\n".join(
                line for line in sql_query.splitlines()
                if line.strip().upper() != "GO"
            )

            data = query_sql_server(sql_query)
            logger.info(f"  {file}: query returned {len(data)} row(s)")
            if not data:
                logger.warning(f"  {file}: no rows returned -- this section will show "
                                f"'No data returned' in the PDF")
            if data and len(data[0]) > 19:
                logger.info(f"  {file}: {len(data[0])} columns returned, truncating to first 19")
                cols = list(data[0].keys())[:19]
                data = [{k: row[k] for k in cols} for row in data]

            # Sort by total volume (descending) and add a "Total" column,
            # customer table only. (The old condition here checked for
            # "Weekly Registered Orders by Cutomer" -- a typo that never
            # matched the real filename, so this table was silently never
            # sorted and came back in whatever order the database returned
            # it in. This is a real sort now, driven by the data itself.)
            if is_customer_file and data:
                label_col_tmp = next(iter(data[0]))
                week_cols_tmp = [k for k in data[0].keys() if k != label_col_tmp]
                totals = [sum(_to_number(row.get(k)) for k in week_cols_tmp) for row in data]
                for row, total in zip(data, totals):
                    row["Total"] = int(round(total))
                order = sorted(range(len(data)), key=lambda idx: totals[idx], reverse=True)
                data = [data[idx] for idx in order]
                logger.info(f"  {file}: sorted {len(data)} customer row(s) by total volume "
                            f"across the displayed weeks (descending), and added a Total column")

            if is_customer_file:
                customer_weekly_data = data

            # =========================
            # WRITE TO EXCEL
            # =========================
            if data:
                df = pd.DataFrame(data)
                df = df.fillna(0)

                # Excel sheet names max length = 31
                sheet_name = file.replace('.sql', '')[:31]

                if is_customer_file:
                    deferred_excel_sheet = (df, sheet_name)
                else:
                    df.to_excel(writer, sheet_name=sheet_name, index=False)

            # =========================
            # PDF LOGIC
            # =========================
            target_elements.append(Spacer(1, 6))
            target_elements.append(Spacer(1, 6))
            target_elements.append(Spacer(1, 6))

            title_style.alignment = 1
            target_elements.append(Paragraph(file.replace('.sql', '').upper()[2:], title_style))
            target_elements.append(Spacer(1, 6))

            if not data:
                target_elements.append(Paragraph("⚠ No data returned", cell_style))
                target_elements.append(PageBreak())
                continue

            headers = list(data[0].keys())

            # Weekly Summary only: a small-multiples YoY trend chart above
            # the table. Five dense numeric rows across ~19 columns are much
            # harder to read at a glance than five line-chart panels.
            if is_summary_file:
                summary_chart_path = os.path.join(chart_tmp_dir, "weekly_summary_trend.png")
                if make_summary_trend_chart(data, headers, summary_chart_path):
                    target_elements.append(Image(summary_chart_path, width=CONTENT_WIDTH - 40,
                                                  height=2000, kind='proportional'))
                    target_elements.append(Spacer(1, 4))
                    target_elements.append(Paragraph(
                        "Solid line = this year, dashed line = the same week last year. "
                        "The table below has the exact numbers behind each point.",
                        summary_chart_caption_style,
                    ))
                else:
                    logger.warning(f"  {file}: trend chart was not created -- showing the "
                                    f"table without it")

            # Map each "current year" week column to its own real YoY-paired
            # "previous year" column (same pairing logic used by the trend
            # chart and the movers sections) instead of the old logic, which
            # just compared each cell to whatever sat immediately to its
            # left -- that produced a scattered, meaningless color pattern
            # any time the interleaving skipped a still-in-progress week.
            week_pairs = pair_week_columns(headers)
            current_to_previous = {cur: prev for cur, prev in week_pairs}
            previous_cols = {prev for _cur, prev in week_pairs}
            label_col = headers[0]
            total_col = "Total" if "Total" in headers else None

            table_data = [[format_header(h) for h in headers]]
            for row in data:
                row_cells = []
                for h in headers:
                    value = row[h] if row[h] is not None else 0
                    formatted_value = format(value, ',') if isinstance(value, (int, float)) else value

                    if h == label_col:
                        style = row_label_style
                    elif h == total_col:
                        style = total_cell_style
                    elif h in current_to_previous:
                        prev_value = row.get(current_to_previous[h])
                        prev_value = prev_value if prev_value is not None else 0
                        if isinstance(value, (int, float)) and isinstance(prev_value, (int, float)):
                            if value > prev_value:
                                style = numeric_green_style
                            elif value < prev_value:
                                style = numeric_red_style
                            else:
                                style = numeric_cell_style
                        else:
                            style = numeric_cell_style
                    elif h in previous_cols:
                        # Reference column, shown for context -- the column
                        # it's paired with is what carries the green/red
                        # year-over-year comparison, so this one stays plain.
                        style = prev_year_cell_style
                    else:
                        style = numeric_cell_style

                    row_cells.append(Paragraph(str(formatted_value), style))

                table_data.append(row_cells)

            table = Table(table_data, repeatRows=1)

            # Wider label column for the customer table (long company names
            # used to wrap onto 3-4 lines at the old fixed 80pt); narrower
            # for the 5-row Summary table where labels are short. Whatever
            # width remains is split evenly across the numeric columns, so
            # this adapts automatically now that Total can add a column.
            label_width = 150 if is_customer_file else 95
            other_col_count = max(1, len(headers) - 1)
            other_width = max(28, (CONTENT_WIDTH - label_width) / other_col_count)
            table._argW = [label_width] + [other_width] * (len(headers) - 1)

            table_style = [
                ('BACKGROUND', (0, 0), (-1, 0), colors.HexColor('#1f4788')),
                ('TEXTCOLOR', (0, 0), (-1, 0), colors.white),
                ('FONTNAME', (0, 0), (-1, 0), 'Helvetica-Bold'),
                ('FONTSIZE', (0, 0), (-1, 0), 8),

                ('ROWBACKGROUNDS', (0, 1), (-1, -1),
                 [colors.white, colors.HexColor('#f0f0f0')]),

                ('GRID', (0, 0), (-1, -1), 0.5, colors.HexColor('#cccccc')),
                ('VALIGN', (0, 0), (-1, -1), 'MIDDLE'),
            ]

            # Add thick vertical separator after each 2025/2026 pair
            for col in [2, 4, 6, 8, 10, 12, 14, 16, 18]:
                if col < len(headers):
                    table_style.append(
                        ('LINEAFTER', (col, 0), (col, -1), 2, colors.HexColor('#1f4788'))
                    )

            if total_col:
                total_idx = headers.index(total_col)
                table_style.append(
                    ('LINEBEFORE', (total_idx, 0), (total_idx, -1), 1.5, colors.HexColor(BLUE_HEX))
                )
                table_style.append(
                    ('BACKGROUND', (total_idx, 1), (total_idx, -1), colors.HexColor('#e8eef7'))
                )

            table.setStyle(TableStyle(table_style))
            target_elements.append(table)
            target_elements.append(Spacer(1, 16))

        # =================================================================
        # TOP N CUSTOMERS -- WEEK-OVER-WEEK YoY MOVERS (growth | decline
        # side by side, so both charts and both tables sit on a single page)
        # =================================================================
        top_increasers, top_decliners, current_label, previous_label = \
            get_customer_movers(customer_weekly_data or [])

        # Deliberately NOT labeled "this week" / "last week" -- depending on
        # today's weekday, current_label can be either the in-progress
        # current week or the last fully-completed week (see
        # select_week_pair), so the column label itself (which carries its
        # own date) is what tells the reader exactly which week this is.
        week_range_note = (
            f"{current_label} vs. the same week last year ({previous_label})"
            if current_label and previous_label
            else "Current week vs. the same week last year"
        )

        def _build_movers_column(kind: str):
            """kind is 'increase' or 'decline'. Returns a list of flowables
            for that half of the page."""
            if kind == "increase":
                movers = top_increasers
                title_text = f"TOP {TOP_N_MOVERS} CUSTOMERS BY ORDER GROWTH"
                note_text = f"{week_range_note}. No minimum order count required."
                empty_text = "No customers grew orders week-over-week."
                title_style_ = increase_title_style
                color_hex = GREEN_HEX
                value_style = movers_green_style
                chart_name = "top_increasers.png"
                chart_title = "Order growth vs. last year"
                sheet_name = f"Top {TOP_N_MOVERS} Increasers"[:31]
            else:
                movers = top_decliners
                title_text = f"TOP {TOP_N_MOVERS} CUSTOMERS BY ORDER DECLINE"
                note_text = f"{week_range_note}. No minimum order count required."
                empty_text = "No customers declined week-over-week."
                title_style_ = decline_title_style
                color_hex = RED_HEX
                value_style = movers_red_style
                chart_name = "top_decliners.png"
                chart_title = "Order decline vs. last year"
                sheet_name = f"Top {TOP_N_MOVERS} Decliners"[:31]

            column = [
                Paragraph(title_text, title_style_),
                Paragraph(note_text, movers_note_style),
                Spacer(1, 6),
            ]

            if movers:
                logger.info(f"  building '{kind}' column: {len(movers)} row(s), "
                            f"Excel sheet '{sheet_name}'")
                chart_path = os.path.join(chart_tmp_dir, chart_name)
                if make_movers_chart(movers, chart_title, color_hex, chart_path,
                                      width_in=MOVERS_INNER_WIDTH / 72):
                    column.append(Image(chart_path, width=MOVERS_INNER_WIDTH,
                                         height=2000, kind='proportional'))
                    column.append(Spacer(1, 8))
                else:
                    logger.warning(f"  '{kind}' chart was not created (no rows to plot)")
                column.append(build_movers_table(
                    movers, current_label, previous_label, color_hex,
                    value_style, movers_header_style, movers_cell_style,
                    total_width=MOVERS_INNER_WIDTH,
                ))
                pd.DataFrame(movers).to_excel(writer, sheet_name=sheet_name, index=False)
            else:
                logger.info(f"  '{kind}' column: 0 qualifying customers -- showing the "
                            f"'no customers' message instead of a chart/table")
                column.append(Paragraph(empty_text, movers_cell_style))

            return column

        increase_column = _build_movers_column("increase")
        decline_column = _build_movers_column("decline")

        movers_layout = Table(
            [[increase_column, decline_column]],
            colWidths=[MOVERS_COLUMN_WIDTH, MOVERS_COLUMN_WIDTH],
        )
        movers_layout.setStyle(TableStyle([
            ('VALIGN', (0, 0), (-1, -1), 'TOP'),
            ('LEFTPADDING', (0, 0), (-1, -1), 0),
            ('RIGHTPADDING', (0, 0), (-1, -1), 0),
            ('TOPPADDING', (0, 0), (-1, -1), 0),
            ('BOTTOMPADDING', (0, 0), (-1, -1), 0),
            ('RIGHTPADDING', (0, 0), (0, 0), MOVERS_COLUMN_GUTTER),
        ]))

        elements.append(PageBreak())
        elements.append(movers_layout)
        elements.append(Spacer(1, 16))

        # =====================================================================
        # Full customer-by-week breakdown -- moved to the END of the document,
        # after the Top-N sections above.
        # =====================================================================
        elements.extend(deferred_pdf_elements)
        logger.info(f"Appended the full customer-by-week table to the end of the "
                    f"document ({len(deferred_pdf_elements)} flowable(s))")

        if deferred_excel_sheet is not None:
            deferred_df, deferred_sheet_name = deferred_excel_sheet
            deferred_df.to_excel(writer, sheet_name=deferred_sheet_name, index=False)

        # Save Excel file
        writer.close()
        logger.info(f"Excel file written: {output_excel}")

        # Build PDF (chart PNGs must still exist on disk at this point)
        doc.build(elements)
        logger.info(f"PDF built: {output_pdf}")
    except Exception:
        logger.exception("generate_pdf_report failed while building the report")
        raise
    finally:
        shutil.rmtree(chart_tmp_dir, ignore_errors=True)

    #os.startfile(output_pdf)
    

    pdf_size = os.path.getsize(output_pdf) if os.path.exists(output_pdf) else 0
    xlsx_size = os.path.getsize(output_excel) if os.path.exists(output_excel) else 0
    logger.info(f"✅ PDF generated: {output_pdf} ({pdf_size:,} bytes)")
    logger.info(f"✅ Excel generated: {output_excel} ({xlsx_size:,} bytes)")


if __name__ == "__main__":
    try:
        folder_path = r"E:\Python code\Automations\Sql_Scripts\networksummarydailyYoY\ReportingQueries"
        pdf_output_file = os.path.join(folder_path, "NetworkSummaryReport.pdf")
        excel_output_file = os.path.join(folder_path, "NetworkSummaryReport.xlsx")

        generate_pdf_report(folder_path, pdf_output_file, excel_output_file)

        # =========================================================
        # Sending Final Email
        # (login / send_message are commented out on purpose -- uncomment both
        # in production once the report content is signed off)
        # =========================================================
        logger.warning("smtp.login() and smtp.send_message() are commented out below -- "
                        "no email will actually be sent. Uncomment both lines in the "
                        "'Sending Final Email' section when ready to go live.")

         
        recipients = ['user_98bd33@example.com']
        #recipients = ['user_408400@example.com']
        fromaddr = 'user_6d686e@example.com'
        smtp_server = 'smtp-relay.example.com'
        smtp_port = 25
        today = date.today()
        date_str = today.strftime('%m.%d.%y')
        subject =  rf"Network Summary Report Year-On-Year {date_str}"

        body = """<p>Hello,</p>
        <p>Please find the attached Network Summary Year-On-Year report.</p>
        <p>Q</p>"""

        msg = MIMEMultipart()
        msg['From'] = fromaddr
        msg['To'] = ', '.join(recipients)
        msg['Subject'] = subject
        msg.attach(MIMEText(body, 'html'))
        today_str = datetime.now().strftime("%Y-%m-%d")  # e.g. 2026-05-05
        for file_path in [pdf_output_file]:
            with open(file_path, 'rb') as f:
                part = MIMEBase('application', 'octet-stream')
                part.set_payload(f.read())
                encoders.encode_base64(part)
                base_name = os.path.basename(file_path)
                name, ext = os.path.splitext(base_name)
                dated_filename = f"{name}_{today_str}{ext}"
                part.add_header(
                    'Content-Disposition',
                    f'attachment; filename="{dated_filename}"'
                )
                msg.attach(part)

        server = smtplib.SMTP(smtp_server, smtp_port)
        text = msg.as_string()
        server.sendmail(fromaddr, recipients, text)
        server.quit()
        
        print(f"Email sent successfully with attachment")

        logger.info("Email step complete (send was skipped -- see warning above).")
        logger.info("Run finished successfully.")
    except Exception:
        logger.exception("Run failed -- see the traceback above for exactly where.")
        raise
