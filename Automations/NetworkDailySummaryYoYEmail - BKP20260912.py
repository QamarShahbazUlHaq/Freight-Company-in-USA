import pandas as pd
import smtplib
from tabulate import tabulate
import pythoncom
import xlwings as xw
import os
from datetime import date
import time
from datetime import timedelta

from datetime import datetime
import sys
import smtplib
from email.mime.multipart import MIMEMultipart
from email.mime.base import MIMEBase
from email.mime.text import MIMEText
from email import encoders
from datetime import datetime, timedelta
import subprocess
from typing import Any, Dict, List
import pyodbc
from reportlab.lib.pagesizes import A3
from reportlab.lib import colors
from reportlab.lib.styles import ParagraphStyle
from reportlab.platypus import SimpleDocTemplate, Paragraph, Spacer, Table, TableStyle, PageBreak
from reportlab.lib import colors
from reportlab.lib.styles import ParagraphStyle
from reportlab.platypus import Paragraph


log_dir = r"E:\Python code\pythonLogs"
os.makedirs(log_dir, exist_ok=True)
script_name = os.path.splitext(os.path.basename(__file__))[0]
log_file_path = os.path.join(log_dir, f"{script_name}{date.today():%Y%m%d}.txt")
log_file = open(log_file_path, "a", encoding="utf-8")
sys.stdout = sys.stderr = log_file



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
    alignment=1, # Center aligned
    fontName='Helvetica-Bold',
    textColor=colors.white
    )

    date_style = ParagraphStyle(
    name="date_header",
    fontSize=8,
    leading=9,
    alignment=1, # Center aligned
    fontName='Helvetica',
    textColor=colors.white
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
            date_formatted = parts[1] # e.g., '27 Jun'
            
            return [
                Paragraph(year, year_style),
                Paragraph(date_formatted, date_style)
            ]
        except IndexError:
            return Paragraph(col, year_style)
    '''def format_header(col):
        """Convert 'Wed 04/22' → 'Wed<br/>04/22'"""
        col = str(col)
        if " " in col:
            parts = col.split(" ", 1)
            return Paragraph(f"{parts[0]}<br/>{parts[1]}", header_style)
        return Paragraph(col, header_style)
    '''

    # 👉 Create Excel writer
    writer = pd.ExcelWriter(output_excel, engine='xlsxwriter')

    # (your styles stay unchanged...)

    sql_files = [f for f in os.listdir(sql_folder) if f.endswith(".sql")]

    for file in sql_files:
        file_path = os.path.join(sql_folder, file)
        print (f"Processing {file}...")
        if "DAILY REGISTERED ORDERS BY CUSTOMER" in file.upper():
            elements.append(PageBreak())

        with open(file_path, "r", encoding="utf-8-sig") as f:
            sql_query = f.read()

        sql_query = "\n".join(
            line for line in sql_query.splitlines()
            if line.strip().upper() != "GO"
        )

        data = query_sql_server(sql_query)
        if data and len(data[0]) > 19:
            cols = list(data[0].keys())[:19]
            data = [{k: row[k] for k in cols} for row in data]
        if "Weekly Registered Orders by Cutomer" in file:
            if data:
                first_col = next(iter(data[0]))
                data = sorted(
                    data,
                    key=lambda row: (
                        row[first_col] is None,
                        row[first_col] if row[first_col] is not None else ""
                    )
                )
        # =========================
        # ✅ WRITE TO EXCEL
        # =========================
        if data:
            df = pd.DataFrame(data)
            df = df.fillna(0)

            # Excel sheet names max length = 31
            sheet_name = file.replace('.sql', '')[:31]

            df.to_excel(writer, sheet_name=sheet_name, index=False)

        # =========================
        # PDF LOGIC (unchanged)
        # =========================
        elements.append(Spacer(1, 6))
        elements.append(Spacer(1, 6))
        elements.append(Spacer(1, 6))

        title_style.alignment = 1
        elements.append(Paragraph(file.replace('.sql','').upper()[2:], title_style))
        elements.append(Spacer(1, 6))

        if not data:
            elements.append(Paragraph("⚠ No data returned", cell_style))
            elements.append(PageBreak())
            continue

        headers = list(data[0].keys())

        table_data = [[format_header(h) for h in headers]]
        flag=0
        for row in data:
            flag=0
            row_cells = []
            for i, h in enumerate(headers):
                value = row[h] if row[h] is not None else 0
                formatted_value = format(value, ',') if isinstance(value, (int, float)) else value

                style = cell_style

                if i < len(headers) - 1:
                    left_value = row[headers[i - 1]]
                    left_value = left_value if left_value is not None else 0

                    if isinstance(value, (int, float)) and isinstance(left_value, (int, float)):
                        if value > left_value   and flag==0:
                            style = GreenCell
                        elif value < left_value  and flag==0:
                            style = RedCell
                #rint(left_value,value,flag   )
                flag = 1 - flag
                row_cells.append(Paragraph(str(formatted_value), style))

            table_data.append(row_cells)

        table = Table(table_data, repeatRows=1)
        table._argW = [80] + [35] * (len(headers) - 1)

        table_style = [
            ('BACKGROUND', (0, 0), (-1, 0), colors.HexColor('#1f4788')),
            ('TEXTCOLOR', (0, 0), (-1, 0), colors.white),
            ('FONTNAME', (0, 0), (-1, 0), 'Helvetica-Bold'),
            ('FONTSIZE', (0, 0), (-1, 0), 8),

            ('ROWBACKGROUNDS', (0, 1), (-1, -1),
            [colors.white, colors.HexColor('#f0f0f0')]),

            ('GRID', (0, 0), (-1, -1), 0.5, colors.HexColor('#cccccc')),
        ]

        # Add thick vertical separator after each 2025/2026 pair
        # Column 0 = Orders
        for col in [2, 4, 6, 8, 10, 12, 14, 16, 18]:
            if col < len(headers):
                table_style.append(
                    ('LINEAFTER', (col, 0), (col, -1), 2, colors.HexColor('#1f4788'))
                )

        table.setStyle(TableStyle(table_style))
        '''
        table.setStyle(TableStyle([
            ('BACKGROUND', (0, 0), (-1, 0), colors.HexColor('#1f4788')),
            ('TEXTCOLOR', (0, 0), (-1, 0), colors.white),
            ('FONTNAME', (0, 0), (-1, 0), 'Helvetica-Bold'),
            ('FONTSIZE', (0, 0), (-1, 0), 8),

            ('ROWBACKGROUNDS', (0, 1), (-1, -1),
             [colors.white, colors.HexColor('#f0f0f0')]),

            ('GRID', (0, 0), (-1, -1), 0.5, colors.HexColor('#cccccc')),
        ]))
    '''
        elements.append(table)
        elements.append(Spacer(1, 16))

    # 👉 Save Excel file
    writer.close()

    # 👉 Build PDF
    doc.build(elements)

    print(f"✅ PDF generated: {output_pdf}")
    print(f"✅ Excel generated: {output_excel}")

if __name__ == "__main__":
    folder_path = r"E:\Python code\Automations\Sql_Scripts\networksummarydailyYoY\ReportingQueries"
    pdf_output_file = os.path.join(folder_path, "NetworkSummaryReport.pdf")
    excel_output_file = os.path.join(folder_path, "NetworkSummaryReport.xlsx")

    generate_pdf_report(folder_path, pdf_output_file,excel_output_file)
    

# Sending Final Email



    # Email Configuration
    #os.startfile(pdf_output_file)
    #receiver_email = ['user_408400@example.com']
    receiver_email = ['user_98bd33@example.com','user_408400@example.com']
    sender_email = 'user_408400@example.com'
    smtp_server = 'smtp.gmail.com'
    smtp_port = 587
    smtp_username = 'masked_user'
    smtp_password = "********"
    today = date.today()
    date_str = today.strftime('%m.%d.%y')
    subject = rf"Network Summary Report Year-On-Year {date_str}"

    body = """<p>Hello,</p>
    <p>Please find the attached Network Summary Year-On-Year report.</p>
    <p>Q</p>"""

 
    message = MIMEMultipart()
    message['From'] = sender_email
    message['To'] = ', '.join(receiver_email)
    message['Subject'] = subject
    message.attach(MIMEText(body, 'html'))

    today_str = datetime.now().strftime("%Y-%m-%d")  # e.g. 2026-05-05

    for file_path in [pdf_output_file, excel_output_file]:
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
            message.attach(part)

    with smtplib.SMTP(smtp_server, smtp_port) as smtp:
        smtp.starttls()
        smtp.login(smtp_username, smtp_password)
        smtp.send_message(message)

    print(f"Email sent successfully with attachment")
