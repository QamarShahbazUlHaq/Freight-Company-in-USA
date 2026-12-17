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


yesterday = date.today() - timedelta(1)
summaryname = ('Orders Without Delivery Window ' + yesterday.strftime('%m/%d/%y'))


server = 'masked-server.example.local' 
database = 'tagnet' 
username = 'masked_user' 
password = '********'

sqlprocedure = "dbo.SP_tagnet_Reports_GetOrdersWithoutDeliveryWindow"
params1 = "1"
params2 = "2"
#recipients1 = ['user_17a4fe@example.com']
#recipients2 = ['user_17a4fe@example.com']
recipients1 = ['user_8a9c12@example.com','user_36dd03@example.com','user_17a4fe@example.com', 'user_20d835@example.com','user_aaf400@example.com','user_8b390a@example.com','user_069acb@example.com', 'user_0aa22c@example.com']
recipients2 = ['user_284041@example.com','user_17a4fe@example.com','user_6a756c@example.com','user_36dd03@example.com']



csvfile1 = 'E:\\Python code\\files\\onetemp.csv'
csvfile2 = 'E:\\Python code\\files\\twotemp.csv'
excelfile1 = 'E:\\Python code\\files\\onetemp.xlsx'
excelfile2 = 'E:\\Python code\\files\\twotemp.xlsx'



smtp2 = 'smtp-relay.example.com'
port2 = 25
fromaddr = 'user_6d686e@example.com'
#recipients = ['user_17a4fe@example.com']
#recipients = ['user_17a4fe@example.com']

subject = summaryname

def StoredProcedure2Csv(server, database, username, password, sqlprocedure,params, csvfile):

    cnxn = pyodbc.connect('DRIVER={ODBC Driver 17 for SQL Server};SERVER='+server+';DATABASE='+database+';UID='+username+';PWD='+ password)
    cursor = cnxn.cursor()
    cursor.execute("{CALL "+sqlprocedure +" (?)}", params)

    columns = [column[0] for column in cursor.description]
    rows = cursor.fetchall()


    #.decode("utf-8")
    cursor.close()

    my_file = open(csvfile, 'wb')
    wr = csv.writer(my_file)
    wr.writerow(columns)
    for row in rows:
        wr.writerow(row)

    return csvfile


def ExcelTabs(csvfile, excelfile):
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
    workbook  = xlsxwriter.Workbook(excelfile)
    workbook.close()
    writer = pd.ExcelWriter(excelfile, engine='xlsxwriter')
    workbook = writer.book
    df = pd.read_csv(csvfile, encoding='utf-8')
    df.to_excel(writer, sheet_name = 'Summary', index=False, encoding='utf-8')

    w0 = writer.sheets['Summary']
    w0.set_column('A:B', 19)
    w0.set_column('C:C', 20)
    w0.set_column('D:E', 17)
    w0.set_column('F:F', 22)
    w0.set_column('G:H', 11)
    w0.set_column('I:J', 21)
    w0.set_column('K:M', 13)

    writer.save()



def email_data(recipients, excelfile, fromaddr, password2, smtp2, port2, sqlprocedure, subject):

    msg = MIMEMultipart()
    msg['From'] = fromaddr
    msg['To'] = ', '.join(recipients)
    msg['Subject'] = subject
    part = MIMEBase('application', 'octet-stream')
    part.set_payload(open(excelfile, 'rb').read())
    encoders.encode_base64(part)
    part.add_header('Content-Disposition', 'attachment; filename=' + sqlprocedure + '.xlsx')
    msg.attach(part)

    server = smtplib.SMTP(smtp2, port2)
    text = msg.as_string()
    server.sendmail(fromaddr, recipients, text)
    server.quit()

def one():
   StoredProcedure2Csv(server, database, username, password, sqlprocedure,params1, csvfile1)
   ExcelTabs(csvfile1, excelfile1)

def two():
   StoredProcedure2Csv(server, database, username, password, sqlprocedure,params2, csvfile2)
   ExcelTabs(csvfile2, excelfile2)


def main():
    one()
    two()
    df1 = pd.read_csv(csvfile1)
    content1 = df1.empty
    #print(content1)

    df2 = pd.read_csv(csvfile2)
    content2 = df2.empty
    #print(content2)


    if content1 == False:
        #print(content1)
        email_data(recipients1, excelfile1, fromaddr, password2, smtp2, port2, sqlprocedure, subject)
    else:
        print("Query 1 No Result")
    if content2 == False:
        #print(content2)
        email_data(recipients2, excelfile2, fromaddr, password2, smtp2, port2, sqlprocedure, subject)
    else:
        print("Query 2 No Result")


main()