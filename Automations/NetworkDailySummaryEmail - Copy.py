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

# Run NSDDataProcessing.py at the start
print("Starting NSDDataProcessing.py...")
subprocess.run(["python", "NSDDataProcessing.py"])
print("NSDDataProcessing.py completed successfully")

def ProcessNetworkSummaryForToday(filepath: str):
    app = xw.App(visible=False, add_book=False)
    app.display_alerts = False

    #wb = app.books.open(filepath)
    wb = app.books.open(filepath, update_links=False, read_only=False)
    ws = wb.sheets["Daily-Summary"]
    c1_value = ws.range("C1").value
    if isinstance(c1_value, datetime):
        c1_value = c1_value.date()
    delta = date.today() - c1_value
    print(delta)
    CopyShiftCopyRange="D262:D337"
    for i in range(delta.days - 1):
        print (f'Adding one Row to Daily Files for Day Number: {i+1}  ')
        print ('  Adding one column to Daily Summary ')
        ws.range("C:C").insert(shift="right")
        ws.range("D:D").copy(ws.range("C:C"))
        ws.range( CopyShiftCopyRange).copy()
        ws.range(CopyShiftCopyRange).paste(paste='values')
        print ('  Adding one column to Daily onboards ')
        ws = wb.sheets["Daily-Onboards"]
        ws.range("C:C").insert(shift="right")
        ws.range("D:D").copy(ws.range("C:C"))

    print ('Refreshing data from SQL Server ')
    wb.api.RefreshAll()
    print ('waiting for 5 minutes for the queries to complete' )
    app.api.CalculateUntilAsyncQueriesDone()
    print ('Sleep is starting' )
    time.sleep(100)
    print ('Sleep is done' )

    while app.api.CalculationState != 0:  # 0 = xlDone
        print ('sleeping for 5 seconds' )
        time.sleep(5)
    
    if date.today().weekday() == 6:  #   (Saturday=6)
        ws = wb.sheets["Daily-Summary"]
        print('Copying Monday formulas J8:K14 -> C8:D14')
        ws.range("J8:K14").api.Copy()
        ws.range("C8").api.PasteSpecial(Paste=-4123)  # xlPasteFormulas

        ws = wb.sheets["Daily-Onboards"]
        print('Copying Monday formulas J8:K14 -> C8:D14')
        ws.range("J8:K14").api.Copy()
        ws.range("C8").api.PasteSpecial(Paste=-4123)  # xlPasteFormulas
        print ('Adding one column to weekly Summary ')
        ws = wb.sheets["Weekly-Summary"]
        ws.range("D:D").insert(shift="right")
        ws.range("E:E").copy(ws.range("D:D"))
        ws.range("E:E").copy()
        ws.range("E:E").paste(paste='values')
        print ('Adding one column to weekly onboards ')
        ws = wb.sheets["Weekly-Onboards"]
        ws.range("D:D").insert(shift="right")
        ws.range("E:E").copy(ws.range("D:D"))
        ws.range("E:E").copy()
        ws.range("E:E").paste(paste='values')
        
  
    today = date.today()
    date_str = today.strftime('%m.%d.%y')
    new_path = rf"E:\Python code\files\Network Summary Daily\Network Summary {date_str} Formulas.xlsx"
    wb.save(new_path)
    new_path = rf"E:\Python code\files\Network Summary Daily\Network Summary {date_str} Final.xlsx"
    wb.save(new_path)
    wb.close()
    app.quit()
    


log_dir = r"E:\Python code\pythonLogs"
os.makedirs(log_dir, exist_ok=True)
script_name = os.path.splitext(os.path.basename(__file__))[0]
log_file_path = os.path.join(log_dir, f"{script_name}{date.today():%Y%m%d}.txt")
log_file = open(log_file_path, "a", encoding="utf-8")
sys.stdout = sys.stderr = log_file

delta_days = 1
yesterday = date.today() - timedelta(days=delta_days)
date_str = yesterday.strftime('%m.%d.%y')
filepath = rf"E:\Python code\files\Network Summary Daily\Network Summary {date_str} Formulas.xlsx"
print(f"Processing file: {filepath}")
ProcessNetworkSummaryForToday(filepath)

# Path to your file
today = date.today()
date_str = today.strftime('%m.%d.%y')
new_path = rf"E:\Python code\files\Network Summary Daily\Network Summary {date_str} Final.xlsx"

# Sheets to process
target_sheets = [
    "Daily-Summary",
    "Daily-Onboards",
    "Weekly-Summary",
    "Weekly-Onboards",
    "Snapshot"
]
 
# Sheets to delete
delete_sheets = [
    "Network Summary Data",
    "Order Details",
    "Resource",
    "Scheduling (2)",
    "Deliveries",
    "Deliveries (2)"
]

# Open workbook
with xw.App(visible=False) as app:  # invisible Excel instance
    wb = app.books.open(new_path)
    for sheet_name in target_sheets:
        try:
            sht = wb.sheets[sheet_name]
            used_range = sht.used_range
            # Copy values only (removes formulas)
            used_range.value = used_range.value
            print(f"Formulas removed from sheet: {sheet_name}")
        except Exception as e:
            print(f"Error processing {sheet_name}: {e}")
      # Delete unwanted sheets
    for sheet_name in delete_sheets:
        try:
            wb.sheets[sheet_name].delete()
            print(f"Deleted sheet: {sheet_name}")
        except Exception as e:
            print(f"Error deleting {sheet_name}: {e}")
    # Save changes
    wb.save()
 


# Sending Final Email



# Email Configuration
receiver_email = ['user_408400@example.com']
receiver_email = [ 'user_408400@example.com']
sender_email = 'user_408400@example.com'
smtp_server = 'smtp.gmail.com'
smtp_port = 587
smtp_username = 'masked_user'
smtp_password = "********"
subject = rf"Network Summary {date_str} Final"
app = xw.App(visible=False, add_book=False)
try:
    wb = app.books.open(new_path)
    sht = wb.sheets['Snapshot']
    data = sht.range('C3:K9').options(ndim=2).value
    wb.close()
finally:
    app.quit()

if not data:
    body = """<p>Hello,</p>
<p>Snapshot range C3:K9 is empty.</p>
<p>Q</p>"""
else:


    # Format data
    formatted_data = []
    for row in data[1:]:
        formatted_row = []
        for cell in row:
            if isinstance(cell, datetime):
                formatted_row.append(cell.strftime('%m/%d/%y'))
            else:
                formatted_row.append("" if cell is None else f"{int(cell):,}" if isinstance(cell, (int, float)) else str(cell))
        formatted_data.append(formatted_row)

    headers = formatted_data[0]
    rows = formatted_data[1:]

    # Build HTML table
    html_table = """
    <table style="border-collapse: collapse; font-family: Arial; font-size: 13px;">
    """

    # Header row
    html_table += "<tr>"
    for h in headers:
        try:
            dt = datetime.strptime(h, '%m/%d/%y')
            formatted_h = dt.strftime('%a<br>%m/%d')
        except ValueError:
            formatted_h = h
        html_table += f"""
        <th style="border:1px solid #000; padding:6px; background-color:#d9d9d9; text-align:left;">
            {formatted_h}
        </th>
        """
    html_table += "</tr>"

    # Data rows
    for row in rows:
        html_table += "<tr>"
        for cell in row:
            # Right align all values
            align = "right"

            html_table += f"""
            <td style="border:1px solid #000; padding:6px; text-align:{align};">
                {cell}
            </td>
            """
        html_table += "</tr>"

    html_table += "</table>"

    body = f"""
    <p>Hello,</p>

    {html_table}

    <p>Q</p>
    """

message = MIMEMultipart()
message['From'] = sender_email
message['To'] = ', '.join(receiver_email)
message['Subject'] = subject
message.attach(MIMEText(body, 'html'))

with open(new_path, 'rb') as f:
    part = MIMEBase('application', 'octet-stream')
    part.set_payload(f.read())
    encoders.encode_base64(part)
    part.add_header('Content-Disposition', f'attachment; filename="{os.path.basename(new_path)}"')
    message.attach(part)

with smtplib.SMTP(smtp_server, smtp_port) as smtp:
    smtp.starttls()
    smtp.login(smtp_username, smtp_password)
    smtp.send_message(message)

print(f"Email sent successfully with attachment")
