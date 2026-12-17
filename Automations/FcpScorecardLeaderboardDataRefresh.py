#Imports
import datetime
from datetime import date, timedelta
import sys
import pyodbc
import unicodecsv as csv
import xlsxwriter
from xlsxwriter.utility import xl_rowcol_to_cell
import pandas as pd 
import numpy as np

import smtplib
from email.mime.multipart import MIMEMultipart
from email.mime.base import MIMEBase
from email.mime.text import MIMEText
from email import encoders
from pathlib import Path
import pyodbc

#*************************************************************************************************
#************************* Thsi script is executed by NQRRawDataEmail.py *************************
#*************************************************************************************************


server = 'masked-server.example.local' 
database = 'tagnet' 
username = 'masked_user' 
password = '********'


def send_email(body):
    smtp_server = 'smtp.gmail.com'
    smtp_port = 587
    smtp_username = 'masked_user'
    smtp_password = "********"
    today = date.today()
    date_str = today.strftime('%m.%d.%y')
    message = MIMEMultipart()
    message['From'] = 'user_408400@example.com'
    message['To'] = 'user_408400@example.com'
    message['Subject'] = rf"ScoreCard Python Script failed at {date_str}"
    message.attach(MIMEText(body, 'html'))
    with smtplib.SMTP(smtp_server, smtp_port) as smtp:
        smtp.starttls()
        smtp.login(smtp_username, smtp_password)
        smtp.send_message(message)

    print(f"Email sent successfully with attachment")
 

def RunSqlCode():
    print("    Running SQL code to Refresh Tables in SQL Server ...")
    
    # Define the directory containing your SQL scripts
    script_dir = Path(r"E:\Python code\Automations\Sql_Scripts\scorecardleaderboard")

    try:
        # Establish connection
        cnxn = pyodbc.connect(
            'DRIVER={ODBC Driver 17 for SQL Server};'
            f'SERVER={server};DATABASE={database};UID={username};PWD={password}',
            timeout=0,
            autocommit=True
        )
        cursor = cnxn.cursor()
        
        # Iterate through both lowercase .sql and uppercase .SQL files
        for file_path in script_dir.iterdir():
            if file_path.is_file() and file_path.suffix.lower() == '.sql':
                print(f"Executing: {file_path.name}...")
                
                # Read the SQL file content
                try:
                    with open(file_path, 'r', encoding='utf-8') as f:
                        sql_script = f.read()
                    
                    # Execute the script
                    if sql_script.strip():  # Skip empty files
                        cursor.execute(sql_script)
                        print(f"Successfully executed {file_path.name}")
                    else:
                        print(f"Skipped {file_path.name} (File is empty)")
                        
                except Exception as script_error:
                    print(f"Failed to execute {file_path.name}: {script_error}")
                    try:
                        send_email(f"Failed to execute {file_path.name}: {script_error}")
                        sys.exit(1)
                    except Exception as email_err:
                        print(f"Failed to send error email: {email_err}")
                    continue
                    # Optional: use 'continue' to keep running other files, or 'raise' to stop entirely
        
        print("All eligible scripts processed.")
        cursor.close()
        cnxn.close()

    except Exception as e:
        print(f"Database Connection Error: {e}")

def main():
    RunSqlCode()


main()