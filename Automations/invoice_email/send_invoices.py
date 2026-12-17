#!/usr/bin/env python3
"""
send_invoices.py - weekly partner invoice emails, driven by caching.InvoiceEmailToCustomers_Partner.

Replaces the ~35 per-partner scripts (GCCInvoice.py, BTXInvoice.py, ...). For each partner due today it:
  1. logs a run in caching.InvoiceEmailToCustomers_RunLog            (usp_RunStart)
  2. runs the partner's report proc                                  (Partner.ProcName @PartnerID)
  3. builds the attachment exactly like the old script did           (Layout + ColumnFormats)
  4. emails it                                                       (SmtpProfile)
  5. records the invoices sent (DETAIL partners only)                (usp_MarkSent)
  6. closes the run with SENT / NO_DATA / FAILED / TEST              (usp_RunEnd)
One partner failing never stops the others. Exit code is 1 if any partner failed.

Usage
  python send_invoices.py                         # production: every active partner due today
  python send_invoices.py --partner GCC           # one partner, even if inactive / not due today
  python send_invoices.py --dry-run               # build the files only: no email, no database writes
  python send_invoices.py --partner GCC --test-to user_99d502@example.com
                                                  # email only to the test address; logged as TEST,
                                                  # invoices are NOT marked as sent

Settings (DB connection, SMTP, folders) come from invoice_email.ini next to this script
(see invoice_email.ini.example). No passwords live in this file.
"""
import argparse
import configparser
import csv
import io
import logging
import os
import smtplib
import sys
import traceback
from datetime import date, datetime, timedelta
from email import encoders
from email.mime.base import MIMEBase
from email.mime.multipart import MIMEMultipart
from email.mime.text import MIMEText

import pandas as pd
import pyodbc
import xlsxwriter

HERE = os.path.dirname(os.path.abspath(__file__))
log = logging.getLogger("send_invoices")

# Column formats every old script used (also used for the "Past 7 Days" tab of the two-tab statements).
STANDARD_FORMATS = "A:S|14|;U:W|12.5|0.00;X:CA|12.5|$#,##0.00"


# --------------------------------------------------------------------------- settings
def load_settings(path):
    cfg = configparser.ConfigParser(interpolation=None)
    if not cfg.read(path):
        raise SystemExit("Settings file not found: %s (copy invoice_email.ini.example)" % path)
    return cfg


def connect(cfg):
    db = cfg["database"]
    parts = ["DRIVER={%s}" % db.get("driver", "ODBC Driver 17 for SQL Server"),
             "SERVER=%s" % db["server"],
             "DATABASE=%s" % db.get("database", "tagnet")]
    if db.getboolean("trusted_connection", fallback=False):
        parts.append("Trusted_Connection=yes")
    else:
        parts += ["UID=%s" % db["username"], "PWD=%s" % db["password"]]
    cnxn = pyodbc.connect(";".join(parts), autocommit=True,
                          timeout=db.getint("login_timeout", fallback=30))
    cnxn.timeout = db.getint("query_timeout", fallback=900)  # seconds per query
    return cnxn


# --------------------------------------------------------------------------- database
def fetch(cursor):
    """Columns and rows of the first result set that has columns."""
    while cursor.description is None:
        if not cursor.nextset():
            return [], []
    columns = [c[0] for c in cursor.description]
    return columns, [tuple(r) for r in cursor.fetchall()]


def due_partners(cnxn, partner_name):
    cur = cnxn.cursor()
    cur.execute("EXEC caching.InvoiceEmailToCustomers_usp_GetDuePartners @PartnerName = ?", partner_name)
    cols, rows = fetch(cur)
    return [dict(zip(cols, r)) for r in rows]


def run_report(cnxn, partner):
    proc = partner["ProcName"]
    if not proc.replace("_", "").replace(".", "").replace("[", "").replace("]", "").isalnum():
        raise ValueError("Unexpected ProcName: %r" % proc)
    cur = cnxn.cursor()
    cur.execute("EXEC %s @PartnerID = ?" % proc, partner["PartnerID"])
    return fetch(cur)


def run_start(cnxn, partner_id):
    cur = cnxn.cursor()
    cur.execute("EXEC caching.InvoiceEmailToCustomers_usp_RunStart @PartnerID = ?", partner_id)
    return fetch(cur)[1][0][0]


def run_end(cnxn, run_id, status, rows=None, recipients=None, subject=None, attachment=None, error=None):
    cnxn.cursor().execute(
        "EXEC caching.InvoiceEmailToCustomers_usp_RunEnd @RunID=?, @Status=?, @RowsReturned=?, "
        "@Recipients=?, @Subject=?, @AttachmentName=?, @ErrorMessage=?",
        run_id, status, rows, recipients, subject, attachment, error)


def mark_sent(cnxn, partner_id, run_id, columns, rows):
    """Record ControlNumber.InvoiceNo pairs just emailed. Returns how many pairs were passed."""
    if "ControlNumber" not in columns or "InvoiceNo" not in columns:
        log.warning("  no ControlNumber/InvoiceNo columns: nothing to mark")
        return 0
    ci, ii = columns.index("ControlNumber"), columns.index("InvoiceNo")

    def key(v):
        if v is None:
            return None
        s = str(v).strip()
        try:
            return str(int(float(s)))           # numeric(8,0) -> '41558047'
        except ValueError:
            return s if s and "." not in s and "," not in s else None

    pairs = sorted({"%s.%s" % (key(r[ci]), key(r[ii])) for r in rows
                    if key(r[ci]) and key(r[ii])})
    if pairs:
        cnxn.cursor().execute(
            "EXEC caching.InvoiceEmailToCustomers_usp_MarkSent @PartnerID=?, @RunID=?, @Invoices=?",
            partner_id, run_id, ",".join(pairs))
    return len(pairs)


# --------------------------------------------------------------------------- attachment
def rows_to_csv_text(columns, rows, empty_marker=False):
    """Same text the old scripts wrote with unicodecsv (dialect excel, str() of each value, None -> '')."""
    buf = io.StringIO(newline="")
    wr = csv.writer(buf, dialect="excel")
    wr.writerow(columns)
    if not rows and empty_marker:
        wr.writerow(["No info"])                 # NuStep sends an email even when there is no data
    for r in rows:
        wr.writerow(r)
    return buf.getvalue()


def parse_formats(spec):
    out = []
    for part in (spec or "").split(";"):
        if part.strip():
            rng, width, numfmt = (part.split("|") + ["", ""])[:3]
            out.append((rng.strip(), float(width), numfmt.strip()))
    return out


def apply_columns(worksheet, spec, fmt_by_numfmt):
    for rng, width, numfmt in parse_formats(spec):
        if numfmt:
            worksheet.set_column(rng, width, fmt_by_numfmt[numfmt])
        else:
            worksheet.set_column(rng, width)


def write_sheet(writer, df, sheet_name, spec, formats, green_fill=None):
    """One tab, exactly as the old scripts: data from row 2, bold centred header, column widths/formats."""
    df.to_excel(writer, sheet_name=sheet_name, index=False, header=False, startrow=1)
    ws = writer.sheets[sheet_name]
    for col_num, value in enumerate(df.columns.values):
        ws.write(0, col_num, value, formats["header"])
    apply_columns(ws, spec, formats["by_numfmt"])
    if green_fill is not None and "Is_secondary" in df.columns:   # Cornerstone: secondary rows in green
        col = xlsxwriter.utility.xl_col_to_name(df.columns.get_loc("Is_secondary"))
        last = xlsxwriter.utility.xl_col_to_name(len(df.columns) - 1)
        ws.conditional_format("A2:%s%d" % (last, len(df) + 1),
                              {"type": "formula", "criteria": "=$%s2=1" % col, "format": green_fill})
    return ws


def build_xlsx(path, csv_text, partner, period_from, period_to, logo_path):
    layout = (partner["Layout"] or "standard").strip()
    tab = partner["SheetName"]
    writer = pd.ExcelWriter(path, engine="xlsxwriter",
                            datetime_format="mm/dd/yyyy hh:mm:ss", date_format="mm/dd/yyyy")
    wb = writer.book
    format1 = wb.add_format({"num_format": "0.00", "bold": False})
    wb.add_format({"num_format": "mm/dd/yyyy"})                                  # format2 (unused, kept)
    format3 = wb.add_format({"num_format": "#,##0", "bold": True, "align": "center", "border": False})
    format4 = wb.add_format({"num_format": "0", "bold": False})
    format5 = wb.add_format({"num_format": "$#,##0.00", "bold": False})
    formats = {"header": format3, "by_numfmt": {"0.00": format1, "$#,##0.00": format5, "0": format4}}
    for _, _, nf in parse_formats(partner["ColumnFormats"]) + parse_formats(STANDARD_FORMATS):
        if nf and nf not in formats["by_numfmt"]:
            formats["by_numfmt"][nf] = wb.add_format({"num_format": nf, "bold": False})

    def read():
        return pd.read_csv(io.StringIO(csv_text), encoding="utf-8")

    if layout == "statement_two_tab":
        # CornerstoneInvoice3.py: "Past 7 Days" tab (midnight-to-midnight window, Is_secondary in green), then full tab.
        green = wb.add_format({"bg_color": "#C6EFCE", "font_color": "#006100"})
        lo = datetime.combine(period_from, datetime.min.time())
        hi = datetime.combine(period_to, datetime.min.time())
        df2 = read()
        df2["InvoiceDate"] = pd.to_datetime(df2["InvoiceDate"])
        df2 = df2[(df2["InvoiceDate"] >= lo) & (df2["InvoiceDate"] <= hi)]
        write_sheet(writer, df2, "Past 7 Days", STANDARD_FORMATS, formats, green)
        write_sheet(writer, read(), tab, partner["ColumnFormats"], formats, green)

    elif layout == "statement_two_tab_date":
        # Surya_furnitureInvoice.py: window measured from the current time, dates shown without time.
        now = datetime.today()
        lo = now + timedelta(days=int(partner["PeriodFromDays"]))
        hi = now + timedelta(days=int(partner["PeriodToDays"]))
        df2 = read()
        df2["InvoiceDate"] = pd.to_datetime(df2["InvoiceDate"])
        df2 = df2[(df2["InvoiceDate"] >= lo) & (df2["InvoiceDate"] <= hi)]
        df2["InvoiceDate"] = pd.to_datetime(df2["InvoiceDate"]).dt.date
        write_sheet(writer, df2, "Past 7 Days", STANDARD_FORMATS, formats)
        write_sheet(writer, read(), tab, partner["ColumnFormats"], formats)

    elif layout == "arhaus_summary":
        # arhausinvoice.py: "Summary" tab with logo, addresses and a total per invoice, then the detail tab.
        df = read()
        column_sum = df["Total"].sum()
        pivot = pd.pivot_table(df[["InvoiceDate", "InvoiceNo", "Total"]], index="InvoiceNo", values=["Total"],
                               aggfunc={"Total": "sum"}, margins=True, dropna=False, margins_name="Sum")
        pivot.to_excel(writer, sheet_name="Summary", index=False, header=False, startrow=14, startcol=1)
        ws1 = writer.sheets["Summary"]
        for col_num, value in enumerate(pivot.columns.values):
            ws1.write(13, col_num + 1, value, format4)
        for row_num, value in enumerate(pivot.index):
            ws1.write(row_num + 14, 0, value, format4)
        if logo_path and os.path.exists(logo_path):
            ws1.insert_image("A1", logo_path)
        else:
            log.warning("  Arhaus logo not found (%s): Summary tab built without it", logo_path)
        ws1.write(3, 0, "Invoice Date:")
        ws1.write(3, 1, period_from.strftime("%m/%d/%y") + " to " + period_to.strftime("%m/%d/%y"))
        ws1.write(4, 0, "Invoiced To:")
        ws1.write(4, 1, "Arhaus, LLC c/o Concur Invoice Capture")
        ws1.write(5, 1, "10700 Prairie Lakes Dr.")
        ws1.write(6, 1, "Eden Prairie, MN 55344")
        ws1.write(7, 0, "Invoiced From:")
        ws1.write(7, 1, "Progistics Distribution Inc /FragilePak")
        ws1.write(8, 1, "PO Box 5045")
        ws1.write(9, 1, "Hayward, CA 94540")
        ws1.write(10, 0, "Phone#:")
        ws1.write(10, 1, "888-277-6637 x236")
        ws1.write(11, 0, "TaxID:")
        ws1.write(11, 1, "45-5485791")
        ws1.write(12, 0, "Total:")
        ws1.write(12, 1, column_sum)
        ws1.write(13, 0, "Invoice")
        ws1.set_column("A:A", 14, format1)
        ws1.set_column("B:B", 33, format1)
        write_sheet(writer, df, tab, partner["ColumnFormats"], formats)

    elif layout == "standard":
        write_sheet(writer, read(), tab, partner["ColumnFormats"], formats)
    else:
        writer.close()
        raise ValueError("Unknown Layout %r" % layout)
    writer.close()


# --------------------------------------------------------------------------- email
def send_email(cfg, partner, recipients, subject, body, attachment_name, payload):
    msg = MIMEMultipart()
    profile = (partner["SmtpProfile"] or "relay").strip().lower()
    section = cfg["smtp_" + profile]
    from_addr = section.get("from_override") or partner["FromAddress"]
    msg["From"] = from_addr
    msg["To"] = ", ".join(recipients)
    msg["Subject"] = subject
    part = MIMEBase("application", "octet-stream")
    part.set_payload(payload)
    encoders.encode_base64(part)
    part.add_header("Content-Disposition", "attachment; filename=" + attachment_name)
    msg.attach(part)
    msg.attach(MIMEText(body, "plain"))

    server = smtplib.SMTP(section["host"], section.getint("port"), timeout=120)
    try:
        if section.getboolean("starttls", fallback=False):
            server.starttls()
        if section.get("username"):
            server.login(section["username"], section["password"])
        server.sendmail(from_addr, recipients, msg.as_string())
    finally:
        server.quit()
    return from_addr


# --------------------------------------------------------------------------- one partner
def process(cnxn, cfg, partner, args, out_dir):
    name = partner["PartnerName"]
    today = date.today()
    pf = partner["PeriodFromDays"] if partner["PeriodFromDays"] is not None else -7
    pt = partner["PeriodToDays"] if partner["PeriodToDays"] is not None else -1
    period_from, period_to = today + timedelta(days=int(pf)), today + timedelta(days=int(pt))
    subject = partner["SubjectTemplate"].format(**{"from": period_from, "to": period_to, "today": today})
    ext = "csv" if partner["AttachmentType"] == "csv" else "xlsx"
    attachment_name = subject + "." + ext
    recipients = [r.strip() for r in partner["Recipients"].replace(",", ";").split(";") if r.strip()]
    if args.test_to:
        recipients = [args.test_to]

    run_id = None if args.dry_run else run_start(cnxn, partner["PartnerID"])
    rows_n = None
    try:
        columns, rows = run_report(cnxn, partner)
        rows_n = len(rows)
        log.info("%-24s %5d rows", name, rows_n)
        if not rows and not partner["SendIfEmpty"]:
            if run_id:
                run_end(cnxn, run_id, "NO_DATA", 0)
            return "NO_DATA"

        csv_text = rows_to_csv_text(columns, rows, empty_marker=bool(partner["SendIfEmpty"]))
        safe = "".join(c if c.isalnum() or c in " ._-" else "_" for c in attachment_name)
        path = os.path.join(out_dir, "%s__%s" % (name.replace(" ", "_"), safe))
        if ext == "csv":
            payload = csv_text.encode("utf-8")
            with open(path, "wb") as f:
                f.write(payload)
        else:
            build_xlsx(path, csv_text, partner, period_from, period_to,
                       cfg.get("paths", "arhaus_logo", fallback=os.path.join(HERE, "Capturelogo.png")))
            with open(path, "rb") as f:
                payload = f.read()
        log.info("  file: %s", path)

        if args.dry_run:
            log.info("  DRY RUN: not emailed. Would go to: %s | %s", "; ".join(recipients), subject)
            return "DRY_RUN"

        send_email(cfg, partner, recipients, subject, partner["BodyText"], attachment_name, payload)
        log.info("  emailed to %s", "; ".join(recipients))
        status = "TEST" if args.test_to else "SENT"
        if status == "SENT" and partner["ReportType"] == "DETAIL":
            n = mark_sent(cnxn, partner["PartnerID"], run_id, columns, rows)
            log.info("  %d invoice lines recorded as sent", n)
        run_end(cnxn, run_id, status, rows_n, "; ".join(recipients), subject, attachment_name)
        return status
    except Exception:
        err = traceback.format_exc()
        log.error("%s FAILED\n%s", name, err)
        if run_id:
            try:
                run_end(cnxn, run_id, "FAILED", rows_n, "; ".join(recipients), subject, attachment_name, err[-4000:])
            except Exception:
                log.error("  could not write FAILED to RunLog:\n%s", traceback.format_exc())
        return "FAILED"


# --------------------------------------------------------------------------- main
def main():
    ap = argparse.ArgumentParser(description="Weekly partner invoice emails")
    ap.add_argument("--partner", help="PartnerName to run (ignores IsActive and RunDays)")
    ap.add_argument("--dry-run", action="store_true", help="build files only: no email, no DB writes")
    ap.add_argument("--test-to", help="send only to this address; logged as TEST; invoices not marked sent")
    ap.add_argument("--config", default=os.path.join(HERE, "invoice_email.ini"))
    args = ap.parse_args()

    cfg = load_settings(args.config)
    base = cfg.get("paths", "output_dir", fallback=os.path.join(HERE, "output"))
    out_dir = os.path.join(base, datetime.now().strftime("%Y-%m-%d_%H%M%S") + ("_dryrun" if args.dry_run else ""))
    os.makedirs(out_dir, exist_ok=True)
    log_dir = cfg.get("paths", "log_dir", fallback=os.path.join(HERE, "logs"))
    os.makedirs(log_dir, exist_ok=True)
    logging.basicConfig(level=logging.INFO, format="%(asctime)s %(levelname)-7s %(message)s",
                        handlers=[logging.StreamHandler(sys.stdout),
                                  logging.FileHandler(os.path.join(log_dir, "send_invoices_%s.log"
                                                                   % date.today().strftime("%Y-%m")))])
    log.info("Start %s%s%s", "DRY RUN " if args.dry_run else "",
             "partner=%s " % args.partner if args.partner else "",
             "test-to=%s" % args.test_to if args.test_to else "")

    cnxn = connect(cfg)
    partners = due_partners(cnxn, args.partner)
    if not partners:
        log.info("No partners due today%s.", " with that name" if args.partner else "")
    results = {}
    for p in partners:
        results[p["PartnerName"]] = process(cnxn, cfg, p, args, out_dir)
    cnxn.close()

    summary = {}
    for name, st in results.items():
        summary.setdefault(st, []).append(name)
    for st, names in sorted(summary.items()):
        log.info("%-8s %d: %s", st, len(names), ", ".join(names))
    return 1 if "FAILED" in summary else 0


if __name__ == "__main__":
    sys.exit(main())
