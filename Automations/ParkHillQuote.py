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


summaryname = ('ParkHill Quote '+ date.today().strftime('%Y%m%d'))
name = ('ParkHill Quote' + date.today().strftime('%Y%m%d'))
server = 'masked-server.example.local' 
database = 'tagnet' 
username = 'masked_user' 
password = '********'
sql = '''
 


SELECT

poh.partnerprimaryorderID PRONum,
--ql.id,
cast(poh.dateadded as date) as [Registered Date],
poh.ShipperName,
poh.ServiceLevel,
poh.Reference1,
poh.Reference2,
pfi.weight,
pfi.quantity [Registered Pieces],
pfi.qbft,
ld.city [Load City],
ld.state [Load State],
ld.zipcode [Load Zipcode],
ul.city [Unload City],
ul.state [Unload State],
ul.zipcode [Unload Zipcode],
ql.base,
ql.beyond,
ql.Transportation,
ql.FSC,
ql.FSC_Perc,
ql.Accessorials,
ql.base+ql.beyond+ql.Transportation+ql.fsc+ql.Accessorials [Total]

--weight, reg pieces, cube, pfi
--ul and ld city state zip

from [dbo].[tagnet_AppointmentSPN_PartnerOrderHeaders] poh

join [dbo].[tagnet_SPNQuoting_OrderQuoteLog] ql
on ql.PartnerPrimaryOrderID = poh.PartnerPrimaryOrderID

LEFT JOIN (SELECT
partnerprimaryorderid,
SUM(Quantity) Quantity,
SUM(Weight) Weight,
SUM(Qbft) Qbft
FROM tagnet_AppointmentSPN_PartnerFreightItems
GROUP BY partnerprimaryorderid
) pfi on pfi.PartnerPrimaryOrderID = poh.PartnerPrimaryOrderID

outer apply (SELECT top 1
AddressType,
Name,
City,
State,
Zipcode
FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints LD
WHERE Addresstype = 'LD'
and poh.PartnerPrimaryOrderID = LD.PartnerPrimaryOrderID) LD

outer apply (SELECT top 1
AddressType,
Name,
City,
State,
Zipcode
FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints UL
WHERE Addresstype = 'UL'
and poh.PartnerPrimaryOrderID = UL.PartnerPrimaryOrderID) UL

where poh.PartnerID = 555 --555, 571 , 529
--and cast(poh.dateadded as date) >= cast(getdate()-14 as date)

order by cast(poh.dateadded as date) asc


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
recipients = ['user_17a4fe@example.com', 'user_646bd4@example.com', 'user_886ba4@example.com', 'user_17a4fe@example.com', 'user_821fd2@example.com']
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
    for col_num, value in enumerate(df.columns.values):
        w0.write(0, col_num, value, format3)
    w0.set_column('A:B', 21)
    w0.set_column('C:D', 21)
    w0.set_column('E:M', 24)
    w0.set_column('P:S', 24, format5)
    w0.set_column('U:V', 24, format5)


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