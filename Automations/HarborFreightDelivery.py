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


summaryname = ('Harbor Freight Daily Delivery Report '+ date.today().strftime('%Y%m%d'))
name = ('HarborFreightDailyDeliveryReport_' + date.today().strftime('%Y%m%d%hh%mm'))

server = 'masked-server.example.local' 
database = 'tagnet' 
username = 'masked_user' 
password = '********'
sql = '''
 
 SELECT
Par.PartnerName as [Customer Name],
orders.PartnerPrimaryOrderID [Tracking],
max(orders.ServiceProviderID) as [FC],
CAST(onb.minob as date) [Onboard Date],
orders.OrderStatus [Status],
orders.ServiceLevel,
poh.shippername,
poh.Reference1 [Sales Order],
poh.Reference2 [PO Number],
UL.Name AS [Consignee],
UL.City AS [DeliveryCity],
UL.State AS [DeliveryState],
CAST(Orders.DLActualArrive as date) [Delivery Date],

pfi.weight,
pfi.quantity as [Pieces],
(SELECT Zone
FROM dbo.tagnet_Geo_Zipcode2Zone AS GeoZ
WHERE GeoZ.Destination_Zipcode = orders.DLZipcode
AND GeoZ.Origin_Zipcode = orders.PUZipcode
AND GeoZ.PartnerID = '2') [Zone],

isnull(MAX(re.notedate), max((lh.dlactualarrive))) [Order Registration Date],

CASE 
    WHEN MIN(vp.dlactualarrive) IS NULL
    THEN MIN(lh.PUActualArrive)
    ELSE MIN(vp.dlactualarrive)
END [Store Pickup/Received at Terminal Date],
MIN(contact1.notedate) [1st Contact to Consignee Date],

Null [Day Delivery Scheduled With Consignee],
(SELECT MAX(DR.EventDate)
FROM dbo.tagnet_AppointmentDispatchSPN_DailyResources dr, 
dbo.tagnet_AppointmentDispatchSPN_Job2Resource jr,
dbo.tagnet_AppointmentSPN_Orders o
WHERE dr.ResourceID = jr.ResourceID
AND o.JobRecID =jr.JobRecID
and o.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
group by o.PartnerPrimaryOrderID
) [Scheduled Delivery Date]





FROM dbo.tagnet_appointmentSPN_Orders Orders

INNER JOIN  dbo.tagnet_AppointmentSPN_Partners Par
ON Par.PartnerID = Orders.PartnerID

INNER JOIN  dbo.tagnet_AppointmentSPN_PartnerOrderHeaders Poh
ON Poh.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID

LEFT JOIN (SELECT partnerprimaryorderid,AddressType, Name, City, State, Zipcode
FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints
WHERE Addresstype = 'LD') as LD
ON Orders.PartnerPrimaryOrderID = LD.PartnerPrimaryOrderID

LEFT JOIN(SELECT PartnerPrimaryOrderID, puzipcode, dlactualarrive, PUActualArrive
FROM dbo.tagnet_appointmentSPN_Orders
WHERE jobtype = 'vendor_pickup'
AND OrderState NOT IN (10,50,82)) vp
ON vp.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID

LEFT JOIN (SELECT PartnerPrimaryOrderID, NoteCode, NoteDate
FROM dbo.tagnet_AppointmentSPN_OrderNotes
WHERE Notecode IN ('1C','2C','3C','MC','1l','2l','3l', 'SI', 'SO')) as contact1
ON contact1.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID

LEFT JOIN (SELECT partnerprimaryorderid,AddressType, Name, City, State, Zipcode
FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints
WHERE Addresstype = 'UL') as UL
ON Orders.PartnerPrimaryOrderID = UL.PartnerPrimaryOrderID

LEFT JOIN (SELECT JobRecId, NewOrderStateId, Min(AuditDate) AD 
FROM tagnet.audit.SPNOrders
GROUP BY JobRecId, NewOrderStateId) sysad
ON sysad.JobRecId = Orders.JobRecID AND sysad.NewOrderStateId = Orders.OrderState

LEFT JOIN(SELECT PartnerPrimaryOrderID, puzipcode, PUActualArrive, DLActualArrive
FROM dbo.tagnet_appointmentSPN_Orders
WHERE jobtype = 'linehaul') lh
ON lh.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID

LEFT JOIN (SELECT PartnerPrimaryOrderID, NoteCode, NoteDate
FROM dbo.tagnet_AppointmentSPN_OrderNotes
WHERE Notecode = 'RE') re
ON re.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID

LEFT JOIN (SELECT
partnerprimaryorderid,
SUM(Quantity) Quantity,
SUM(Weight) Weight,
SUM(Qbft) Qbft
FROM tagnet_AppointmentSPN_PartnerFreightItems
GROUP BY partnerprimaryorderid
) pfi on pfi.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID

LEFT JOIN (SELECT PartnerPrimaryOrderID, MIN(MovementDate) minob
FROM tagnet_AppointmentSPN_OrderMovementEvents ome
JOIN tagnet_AppointmentSPN_Orders o ON o.JobRecID = ome.JobRecID
--WHERE MovementCode = 'SetOnboardScan'
GROUP BY PartnerPrimaryOrderID
) onb on onb.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID


WHERE OrderState IN(5) -- Delivered and Approved
AND orders.JobType = 'Delivery'
AND Par.COPSBillingCustomer IN ('30242'
)

AND (orders.ServiceProviderID not IN (
    SELECT ServiceProviderID FROM tagnet_AppointmentSPN_ServiceProviders
    WHERE ISNULL(MasterSPCode, '' ) <> ''

) )



GROUP BY
Par.PartnerName,
orders.PartnerPrimaryOrderID,
poh.Reference1,
poh.Reference2,
orders.OrderStatus,
orders.ServiceLevel,
LD.City,
UL.Name,
UL.City,
UL.State,
orders.dlsignature,
Orders.DLActualArrive,
pfi.weight,
orders.DLZipcode,
orders.PUZipcode,
poh.shippername,
CAST(onb.minob as date),
pfi.quantity

HAVING MIN(sysad.AD) >= CAST(GETDATE()-1 as date)
ORDER BY Orders.DLActualArrive





  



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
recipients = ['user_f2e488@example.com', 'user_a68436@example.com', 'user_460f83@example.com', 'user_c48433@example.com']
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