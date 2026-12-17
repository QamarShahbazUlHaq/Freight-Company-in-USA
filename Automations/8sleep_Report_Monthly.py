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


summaryname = ('8Sleep FragilePAK Report '+ date.today().strftime('%m/%d/%y'))
name = '8 Sleep FragilePAK Report'
server = 'masked-server.example.local' 
database = 'tagnet' 
username = 'masked_user' 
password = '********'

sql = '''
SELECT
    ord.PartnerPrimaryOrderID [FragilePak tracking #],
    ord.PartnerReference1 [Eight Sleep Reference Number],
    ord.ServiceProviderID [Service Provider],
    items.Skus,
    items.TotalQuantity,
    ord.DLActualarrive [Delivery Date],
    items.SerialNumber
FROM
    (
    SELECT
        PartnerPrimaryOrderID,
        STUFF((SELECT ', ' + Sku + ' x ' + CONVERT(VARCHAR, Quantity)
               FROM dbo.tagnet_AppointmentSPN_PartnerFreightItems i2
               WHERE i2.PartnerPrimaryOrderID = i1.PartnerPrimaryOrderID
               FOR XML PATH('')), 1, 2, '') Skus,
        SUM(Quantity) TotalQuantity,
        MAX(CASE WHEN Sku IN ('10536-S', '10526-S', '10516-S') THEN serialNumber ELSE '' END) SerialNumber
    FROM
        dbo.tagnet_AppointmentSPN_PartnerFreightItems i1
    GROUP BY
        PartnerPrimaryOrderID
    ) items
LEFT JOIN
    tagnet_AppointmentSPN_Orders ord ON ord.partnerprimaryorderid = items.PartnerPrimaryOrderID
WHERE
    ord.partnerid IN (935, 936, 937, 938)
	and ord.DLActualarrive >= DATEADD(month, -1,GETDATE()-1)
	and ord.DLActualarrive < getdate()-1
    --and ord.ServiceProviderID = 'CA099'
    AND ord.jobtype = 'DELIVERY'
    AND ord.orderstate IN (5)
    '''

csvfile = 'E:\\Python code\\files\\'+name+'.csv'
excelfile = 'E:\\Python code\\files\\'+name+'.xlsx'
workbook  = xlsxwriter.Workbook(excelfile) 
workbook.close()
writer = pd.ExcelWriter(excelfile, engine='xlsxwriter')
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
recipients = ['user_5c110e@example.com','user_08fb23@example.com']
#recipients = ['user_2cfee8@example.com','user_17a4fe@example.com', 'user_08fb23@example.com', 'user_f374a7@example.com', 'user_2a0e37@example.com' , 'user_0dd3e3@example.com', 'user_e928fd@example.com', 'user_a467a5@example.com', 'user_2a0e37@example.com', 'user_9f7afb@example.com','user_06a404@example.com']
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
    df.to_excel(writer, sheet_name = 'Orders', index=False, encoding='utf-8')


    w0 = writer.sheets['Orders'] 
    w0.set_column('A:B', 21)
    w0.set_column('C:D', 14)
    w0.set_column('E:L', 13)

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