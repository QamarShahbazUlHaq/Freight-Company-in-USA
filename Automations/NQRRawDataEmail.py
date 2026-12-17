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


import subprocess
import os
import traceback

# Get the current script folder
current_dir = os.path.dirname(os.path.abspath(__file__))
#transform_script = os.path.join(current_dir, "NQRTransformData.py")

# Run the transform script with exception handling and email on failure

summaryname = ('Weekly Network Quality - Raw Data for Delivered and Approved' )
name = ('DELIVERED_AND_APPROVED' )
 
server = 'masked-server.example.local' 
database = 'tagnet' 
username = 'masked_user' 
password = '********'

sql = '''
 select *
from FCT_DELIVERIES_AND_APPROVED
where delivered between 
    CAST(
        CASE 
            WHEN DATEPART(WEEKDAY, GETDATE()) = 2 THEN DATEADD(DAY, -7, GETDATE())  -- If today is Monday, go back 7 days to the Monday of the previous week
            ELSE DATEADD(DAY, -((DATEPART(WEEKDAY, GETDATE()) + 5) % 7) - 7, GETDATE())  -- Otherwise, go back to the Monday of last week
        END
    AS DATE) 
and 
    
    CAST(
        CASE 
            WHEN DATEPART(WEEKDAY, GETDATE()) = 2 THEN DATEADD(DAY, -1, GETDATE())  -- If today is Monday, set last Sunday to yesterday (Sunday of last week)
            ELSE DATEADD(DAY, -((DATEPART(WEEKDAY, GETDATE()) + 4) % 7) - 7, GETDATE())  -- Otherwise, go back to the Sunday of last week
        END
    AS DATE);
    '''

csvfile = 'E:\\Python code\\files\\'+name+'.csv'
excelfile = 'E:\\Python code\\files\\'+name+'.xlsx'
workbook  = xlsxwriter.Workbook(excelfile)
workbook.close()
writer = pd.ExcelWriter(excelfile, engine='xlsxwriter')
#writer2 = csv.DictWriter(csvfile, engine = 'xlswriter')
workbook = writer.book
format1 = workbook.add_format({'num_format': '0.00', 'bold': False})
format2 = workbook.add_format({'num_format': '#,##0', 'bold': False})
format3 = workbook.add_format({'num_format': '#,##0', 'bold': True, 'align': 'Left'})
format4 = workbook.add_format({'num_format': '#,##0.00%', 'bold': False})
format5 = workbook.add_format({'num_format': '$#,##0.00', 'bold': False})
format6 = workbook.add_format({'num_format': 'mm/dd/yy'})

smtp2 = 'smtp-relay.example.com'
port2 = 25
fromaddr = 'user_6d686e@example.com'
recipients = ['user_408400@example.com',
              'user_08dea1@example.com',
              'user_f374a7@example.com',
              'user_5c110e@example.com',
              'user_7bdb4a@example.com']
#recipients = ['user_408400@example.com']
subject = summaryname

def StoredProcedure2Csv():

	cnxn = pyodbc.connect('DRIVER={ODBC Driver 17 for SQL Server};SERVER='+server+';DATABASE='+database+';UID='+username+';PWD='+ password)
	cursor = cnxn.cursor()
	cursor.execute(sql) 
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
    writer = pd.ExcelWriter(excelfile, engine='xlsxwriter',datetime_format='mmm d yyyy hh:mm:ss', date_format='mmmm dd yyyy')
    workbook = writer.book
    df = pd.read_csv(csvfile, encoding='utf-8')
    df.to_excel(writer, sheet_name = 'DELIVERED_AND_APPROVED', index=False, encoding='utf-8')


    w0 = writer.sheets['DELIVERED_AND_APPROVED']
    w0.set_column('A:B', 27)
    w0.set_column('C:D', 27)
    w0.set_column('E:S', 28)
    writer.save()

def email_data():
    msg = MIMEMultipart()
    msg['From'] = fromaddr
    msg['To'] = ', '.join(recipients)
    msg['Subject'] = subject
    part = MIMEBase('application', 'octet-stream')
    part.set_payload(open(excelfile, 'rb').read())
    encoders.encode_base64(part)
    part.add_header('Content-Disposition', 'attachment; filename=' + name + '.xlsx')
    msg.attach(part)

    server = smtplib.SMTP(smtp2, port2)
    text = msg.as_string()
    server.sendmail(fromaddr, recipients, text)
    server.quit()
 

def main():
     
    StoredProcedure2Csv()
    ExcelTabs()
    email_data()

main()