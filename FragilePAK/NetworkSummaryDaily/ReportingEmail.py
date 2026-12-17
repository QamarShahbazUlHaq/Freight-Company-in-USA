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
def generate_pdf_report(sql_folder: str, output_pdf: str):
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

    header_style = ParagraphStyle(
        name="header",
        fontSize=8.5,
        leading=8.5 * 1.2,
        alignment=0,
        fontName='Helvetica-Bold',
        textColor=colors.white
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
    def format_header(col):
        """Convert 'Wed 04/22' → 'Wed<br/>04/22'"""
        col = str(col)
        if " " in col:
            parts = col.split(" ", 1)
            return Paragraph(f"{parts[0]}<br/>{parts[1]}", header_style)
        return Paragraph(col, header_style)

    sql_files = [f for f in os.listdir(sql_folder) if f.endswith(".sql")]

    for file in sql_files:
        file_path = os.path.join(sql_folder, file)
        if "DAILY REGISTERED ORDERS BY CUSTOMER" in file.upper():
            elements.append(PageBreak())
        with open(file_path, "r", encoding="utf-8-sig") as f:
            sql_query = f.read()

        sql_query = "\n".join(line for line in sql_query.splitlines() if line.strip().upper() != "GO")

        data = query_sql_server(sql_query)

        # Section title
        elements.append(Spacer(1, 6))
        elements.append(Spacer(1, 6))
        elements.append(Spacer(1, 6))
        title_style.alignment = 1  # 1 = center alignment
        elements.append(Paragraph(file.replace('.sql','').upper()[2:], title_style))
        elements.append(Spacer(1, 6))

        if not data:
            elements.append(Paragraph("⚠ No data returned", cell_style))
            elements.append(PageBreak())
            continue

        headers = list(data[0].keys())

        # build table
        table_data = [[format_header(h) for h in headers]]

        #for row in data:
        #    table_data.append([Paragraph(str(format(row[h], ',') if isinstance(row[h], (int, float)) and row[h] is not None else row[h] if row[h] is not None else 0), cell_style) for h in headers])

        for row in data:
            row_cells = []
            
            for i, h in enumerate(headers):
                value = row[h] if row[h] is not None else 0
                
                # Format value
                formatted_value = format(value, ',') if isinstance(value, (int, float)) else value
                
                # Default style
                style = cell_style
                
                # Compare with right-side value (if exists)
                if i < len(headers) - 1:
                    right_value = row[headers[i + 1]]
                    right_value = right_value if right_value is not None else 0
                    
                    if isinstance(value, (int, float)) and isinstance(right_value, (int, float)):
                        if value > right_value and any(word in file.lower() for word in ("weekly", "monthly")):
                           style = GreenCell
                        elif value < right_value and any(word in file.lower() for word in ("weekly", "monthly")):
                           style = RedCell
                        else:
                            style = cell_style
                
                row_cells.append(Paragraph(str(formatted_value), style))
            
            table_data.append(row_cells)
        table = Table(table_data, repeatRows=1)
        table._argW = [80] + [35] * (len(headers) - 1)

        table.setStyle(TableStyle([
            # header with gradient effect
            ('BACKGROUND', (0, 0), (-1, 0), colors.HexColor('#1f4788')),
            ('TEXTCOLOR', (0, 0), (-1, 0), colors.white),
            ('FONTNAME', (0, 0), (-1, 0), 'Helvetica-Bold'),
            ('FONTSIZE', (0, 0), (-1, 0), 8),

            # alternating row colors
            ('ROWBACKGROUNDS', (0, 1), (-1, -1), [colors.white, colors.HexColor('#f0f0f0')]),
            ('TEXTCOLOR', (0, 1), (-1, -1), colors.black),

            # body
            ('FONTNAME', (0, 1), (-1, -1), 'Helvetica'),
            ('FONTSIZE', (0, 1), (-1, -1), 7),

            # alignment
            ('ALIGN', (0, 0), (-1, -1), 'LEFT'),
            ('VALIGN', (0, 0), (-1, -1), 'MIDDLE'),

            # grid
            ('GRID', (0, 0), (-1, -1), 0.5, colors.HexColor('#cccccc')),
            ('LINEABOVE', (0, 0), (-1, 0), 1.5, colors.HexColor('#1f4788')),
            ('LINEBELOW', (0, -1), (-1, -1), 1.5, colors.HexColor('#1f4788')),

            # compact padding
            ('TOPPADDING', (0, 0), (-1, -1), 3),
            ('BOTTOMPADDING', (0, 0), (-1, -1), 3),
            ('LEFTPADDING', (0, 0), (-1, -1), 3),
            ('RIGHTPADDING', (0, 0), (-1, -1), 3),
        ]))

        elements.append(table)
        elements.append(Spacer(1, 16))
       

    doc.build(elements)
    print(f"✅ PDF generated successfully: {output_pdf}")


# ---------------------------
# RUN
# ---------------------------
if __name__ == "__main__":
    folder_path = r"C:\Users\user\Documents\FragilePAK\NetworkSummaryDaily\ReportingQueries"
    output_file = os.path.join(folder_path, "NetworkSummaryReport.pdf")

    generate_pdf_report(folder_path, output_file)
    os.startfile(output_file)
