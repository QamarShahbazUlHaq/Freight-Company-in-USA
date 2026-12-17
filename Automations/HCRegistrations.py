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


summaryname = ('Houston Charleston Registrations')
name = ('HoustonCharleston Registrations' )

server = 'masked-server.example.local' 
database = 'tagnet' 
username = 'masked_user' 
password = '********'
sql = '''
 
SELECT delivery.PartnerPrimaryOrderID,header.DateAdded as RegDate,
header.ShipperName,
header.Reference1 as SO, header.Reference2 as PO, items.*, delivery.OrderStatus as DeliveryStatus, vp.OrderStatus as PickupStatus
FROM tagnet_AppointmentSPN_PartnerOrderHeaders header
INNER JOIN tagnet_AppointmentSPN_PartnerFreightItems items on header.PartnerPrimaryOrderID = items.PartnerPrimaryOrderID
INNER JOIN tagnet_AppointmentSPN_PartnerAddressPoints pap on pap.PartnerPrimaryOrderID = header.PartnerPrimaryOrderID and pap.AddressType = 'LD'
CROSS APPLY (SELECT top 1 * FROM tagnet_AppointmentSPN_OrderS WHERE PartnerPrimaryOrderID = header.PartnerPrimaryOrderID AND JobType = 'DELIVERY' ORDER BY CreatedDate DESC) delivery
CROSS APPLY (SELECT top 1 * FROM tagnet_AppointmentSPN_OrderS WHERE PartnerPrimaryOrderID = header.PartnerPrimaryOrderID AND JobType = 'VENDOR_PICKUP' AND OrderState NOT IN (10,50) ORDER BY CreatedDate DESC) vp
WHERE header.PartnerID IN (171, 361)
AND ISNULL(delivery.BillingStatusCode, '') = ''
--AND pap.Zipcode = '77507'
AND( ShipperName LIKE '%Charleston%' OR ShipperName LIKE '%Houston%' )

--yesterday
AND header.DateAdded >= CAST(GETDATE()-7 as date)
AND header.DateAdded < CAST(GETDATE() as date)

ORDER BY delivery.DLAddress1, delivery.DLCity, delivery.PartnerPrimaryOrderID



  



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
recipients = ['user_17a4fe@example.com','user_c6ad9b@example.com']
#recipients = ['user_17a4fe@example.com']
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
    part.set_payload(open(csvfile, 'rb').read())
    encoders.encode_base64(part)
    part.add_header('Content-Disposition', 'attachment; filename=' + name + '.csv')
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