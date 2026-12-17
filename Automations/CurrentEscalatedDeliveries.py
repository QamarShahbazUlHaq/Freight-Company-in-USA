#Imports
import datetime
from datetime import date, timedelta, datetime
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



summaryname = ('Current Escalated Deliveries '+ datetime.now().strftime('%m/%d/%y %I:%M %p'))


server = 'masked-server.example.local' 
database = 'tagnet' 
username = 'masked_user' 
password = '********'
sqlprocedure = "tagnet_Parker_CurrentEscalatedDeliveries"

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

esmtp = 'smtp-relay.example.com'
eport = 25
efromaddr = 'user_6d686e@example.com'
#erecipients = ['user_17a4fe@example.com','user_284041@example.com', 'user_c6ad9b@example.com',
 #                 'user_2f7ec6@example.com','user_5681ae@example.com','user_2dab84@example.com','user_8a8024@example.com',
  #                'user_2545fd@example.com','user_554918@example.com','user_ceafe5@example.com',
   #               'user_0b3471@example.com']
erecipients = ['user_17a4fe@example.com', 'user_cb6fb8@example.com', 'user_dc3ab7@example.com', 'user_17a4fe@example.com']
#erecipients = ['user_17a4fe@example.com' ]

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
  #global df

  #df = pd.DataFrame.from_dict(results)
  #df = df[['ServiceProviderID','PartnerPrimaryOrderID','LastNoteDate', 'Username','LastUserNote']]
  #df = df.sort_values(by=['ServiceProviderID'])

def ExcelTabs():
    workbook  = xlsxwriter.Workbook(excelfile)
    workbook.close()
    writer = pd.ExcelWriter(excelfile, engine='xlsxwriter',datetime_format='mmm d yyyy hh:mm:ss', date_format='mmmm dd yyyy')
    workbook = writer.book
    df = pd.read_csv(csvfile, encoding='utf-8')
    df.to_excel(writer, sheet_name = 'Deliveries', index=False, encoding='utf-8')
    df = df[['ServiceProviderID','PartnerPrimaryOrderID','LastNoteDate', 'Username','LastUserNote']]


    w0 = writer.sheets['Deliveries']
    w0.set_column('A:B', 25)
    w0.set_column('C:D', 25)
    w0.set_column('E:L', 25)
   # w0.set_column('M:M', 25)

    writer.save()

def email_data():

    msg = MIMEMultipart()
    msg['From'] = efromaddr
    msg['To'] = ', '.join(erecipients)
    msg['Subject'] = subject
    part = MIMEBase('application', 'octet-stream')
    part.set_payload(open(excelfile, 'rb').read())
    encoders.encode_base64(part)
    part.add_header('Content-Disposition', 'attachment; filename=' + sqlprocedure + '.xlsx')
    msg.attach(part)

    server = smtplib.SMTP(esmtp, eport)
    text = msg.as_string()
    server.sendmail(efromaddr, erecipients, text)
    server.quit()

def main():
  StoredProcedure2Csv()
  ExcelTabs()
  email_data()

main()
