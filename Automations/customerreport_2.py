import codecs
import datetime
from datetime import date, timedelta
import sys
import pyodbc
import unicodecsv as csv
import xlsxwriter
from xlsxwriter.utility import xl_rowcol_to_cell
import pandas as pd
import numpy as np
import zipfile
import os

import smtplib
from email.mime.multipart import MIMEMultipart
from email.mime.base import MIMEBase
from email.mime.text import MIMEText
from email import encoders
summaryname = ('Customer Report 2 '+ date.today().strftime('%m/%d/%y'))

server = 'masked-server.example.local' 
database = 'tagnet'
username = 'masked_user'
password = '********'
sqlprocedure = "tagnet_Parker_CustomerReport2"




csvfile = 'E:\\Python code\\files\\'+sqlprocedure+'.csv'
excelfile = 'E:\\Python code\\files\\'+sqlprocedure+'.xlsx'
workbook  = xlsxwriter.Workbook(excelfile)
workbook.close()
writer = pd.ExcelWriter(excelfile, engine='xlsxwriter')
workbook = writer.book
format1 = workbook.add_format({'num_format': '0.00', 'bold': False})
format2 = workbook.add_format({'num_format': '#,##0', 'bold': False})
format3 = workbook.add_format({'num_format': '#,##0', 'bold': True, 'align': 'Left'})
format4 = workbook.add_format({'num_format': '#,##0.00%', 'bold': False})
format5 = workbook.add_format({'num_format': '$#,##0.00', 'bold': False})
format6 = workbook.add_format({'num_format': 'dd/mm/yy', 'bold': False})

smtp2 = 'smtp-relay.example.com'
port2 = 25
fromaddr = 'user_6d686e@example.com'
recipients = ['user_17a4fe@example.com','user_a988d9@example.com','user_927909@example.com','user_4b733a@example.com','user_bdc19e@example.com','user_f374a7@example.com','user_c6ad9b@example.com','user_8a9c12@example.com', 'user_f2a80a@example.com','user_08dea1@example.com', 'user_8bdafe@example.com', 'user_bfe7b8@example.com','user_746014@example.com','user_7bdb4a@example.com','user_d9c9e1@example.com']

subject = summaryname

def StoredProcedure2Csv():

    cnxn = pyodbc.connect('DRIVER={ODBC Driver 17 for SQL Server};SERVER='+server+';DATABASE='+database+';UID='+username+';PWD='+ password)
    cursor = cnxn.cursor()
    cursor.execute("{CALL "+sqlprocedure+"}")

    columns = [column[0] for column in cursor.description]
    rows = cursor.fetchall()

        #.decode("utf-8")
    cursor.close()

    my_file = open(csvfile, 'wb')
    wr = csv.writer(my_file)
    wr.writerow(columns)

    if not rows:
        sys.exit()
    else:
     for row in rows:
         wr.writerow(row)

def ExcelTabs():
    workbook  = xlsxwriter.Workbook(excelfile)
    workbook.close()
    writer = pd.ExcelWriter(excelfile, engine='xlsxwriter')
    workbook = writer.book
    df = pd.read_csv(csvfile, encoding='utf-8')
    df.to_excel(writer, sheet_name = 'CustomerReport2', index=False, encoding='utf-8')

    worksheet1 = writer.sheets['CustomerReport2']
    worksheet1.set_column('A:B', 20)
    worksheet1.set_column('C:C', 9)
    worksheet1.set_column('D:D', 25)
    worksheet1.set_column('E:E', 12)
    worksheet1.set_column('F:F', 9)
    worksheet1.set_column('G:G', 30)
    worksheet1.set_column('H:H', 21)
    worksheet1.set_column('I:L', 19)

    writer.save()

def email_data():
    # Create a zip file of the Excel report
    zipfile_name = excelfile.replace('.xlsx', '.zip')
    with zipfile.ZipFile(zipfile_name, 'w') as zipf:
        zipf.write(excelfile, os.path.basename(excelfile), compress_type=zipfile.ZIP_DEFLATED)

    # Email the compressed zip file
    msg = MIMEMultipart()
    msg['From'] = fromaddr
    msg['To'] = ', '.join(recipients)
    msg['Subject'] = subject

    # Attach the zipped file
    part = MIMEBase('application', 'octet-stream')
    part.set_payload(open(zipfile_name, 'rb').read())
    encoders.encode_base64(part)
    part.add_header('Content-Disposition', 'attachment; filename=' + os.path.basename(zipfile_name))
    msg.attach(part)

    # Send the email
    server = smtplib.SMTP(smtp2, port2)
    text = msg.as_string()
    server.sendmail(fromaddr, recipients, text)
    server.quit()

def main():
    StoredProcedure2Csv()
    ExcelTabs()
    email_data()

main()