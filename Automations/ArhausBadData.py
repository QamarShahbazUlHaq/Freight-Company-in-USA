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


summaryname = ('Arhaus Report '+ date.today().strftime('%Y%m%d'))
name = ('ArhausReport_' + date.today().strftime('%Y%m%d%hh%mm'))
server = 'masked-server.example.local' 
database = 'tagnet' 
username = 'masked_user' 
password = '********'
sql = '''
 

SELECT
orders.PartnerprimaryorderID,
poh.Reference1,
onbdate.onb [Onboard],
pfi.sku [SKU],
pfi.Description [Piece Name],
--pfi.Quantity [Count],
--DELIVERY.DEL,
pfi.height,
pfi.width,
pfi.length,
pfi.weight,
pfi.qbft

FROM dbo.tagnet_appointmentSPN_Orders Orders

OUTER APPLY(
        SELECT MIN(ome.movementdate) onb
    FROM dbo.tagnet_AppointmentSPN_OrderMovementEvents ome
        JOIN dbo.tagnet_appointmentSPN_Orders ord ON ome.JobRecID = ord.JobRecID
    WHERE ORD.PARTNERID = ORDERS.PARTNERID
    AND ord.partnerprimaryorderid =  Orders.partnerprimaryorderid
    AND  MovementFacilityId NOT IN('ASN', 'NC012', 'IL012', 'WA029', 'DDDC', 'WDDC', 'WCDC', 'ACKTX', 'CA043', 'CO007','LVSAC','NC011', 'NJ008', 'SCDCH', 'SCDCO','SCDDP','SCDDV','SCDPT')
        AND MovementCode IN ('SetOnboardScan','SetTruckLoad','SetTruckUnload')
        
    GROUP BY partnerprimaryorderid) Onbdate

JOIN tagnet_AppointmentSPN_PartnerFreightItems pfi
ON orders.PartnerPrimaryOrderID = pfi.PartnerPrimaryOrderID AND orders.partnerid = pfi.partnerid

INNER JOIN  dbo.tagnet_AppointmentSPN_PartnerOrderHeaders Poh
ON Poh.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID

outer apply(
select max(ord.DLActualArrive) del
from dbo.tagnet_AppointmentSPN_Orders ord
where ord.partnerprimaryorderid = orders.partnerprimaryorderid
and jobtype = 'DELIVERY'
 AND ord.orderstate IN(5)
    AND OrderState NOT IN (10,50,82)
    AND ord.ServiceLevel NOT IN('Will Call', 'Return', 'Handling Fee', 'Swap Out'))DELIVERY



WHERE

orders.JobType = 'Delivery'
AND orders.PartnerID = 453
AND orders.ServiceProviderID NOT IN (
    SELECT ServiceProviderID FROM tagnet_AppointmentSPN_ServiceProviders
    WHERE ISNULL(MasterSPCode, '' ) <> ''
)

AND Onbdate.ONB IS NOT NULL
AND DELIVERY.del IS NULL
and cast(onbdate.onb as date) >= cast(getdate()-100 as date)
--and cast(onbdate.onb as date) < cast(getdate() as date)
--and orders.orderstate in (5, 9, 58, 66)

group by
pfi.height,
onbdate.onb,
pfi.weight,
pfi.length,
pfi.width,
pfi.qbft,
--DELIVERY.DEL,
poh.Reference1,
pfi.sku,
pfi.Description,
--pfi.Quantity,
orders.PartnerPrimaryOrderID

having pfi.weight = 0 or pfi.length = 0 or pfi.qbft = 0 or pfi.height = 0 or pfi.width = 0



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
recipients = ['user_8bdafe@example.com']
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
    w0.set_column('C:D', 21)
    w0.set_column('E:M', 24)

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