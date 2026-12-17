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


summaryname = ('FragilePAK_DeliveryHubScoreCard_ '+ date.today().strftime('%Y%m%d'))
name = ('FragilePAK_DeliveryHubScoreCard_' + date.today().strftime('%Y%m%d'))

server = 'masked-server.example.local' 
database = 'tagnet' 
username = 'masked_user' 
password = '********'

sql = '''
 


BEGIN

SELECT
--Par.PartnerName,
orders.JobControlNumber,
sps.SPPhysicalCity + ', ' + sps.SPPhysicalState [HubName],
poh.Reference1 [ArhausOrderNumber],
poh.Reference2 [ArhausModifiedOrderNumber],
orders.PartnerPrimaryOrderID [ProviderOrderNumber],

(SELECT Zone
FROM dbo.tagnet_Geo_Zipcode2Zone AS GeoZ
WHERE GeoZ.Destination_Zipcode = orders.DLZipcode
AND GeoZ.Origin_Zipcode = orders.PUZipcode
AND GeoZ.PartnerID = '2') [Zone],

pfi.sku [SKU],
pfi.Quantity [SKUQty],
--pfi.QuantityOnboarded,
(SELECT MIN(Notedate) FROM dbo.tagnet_AppointmentSPN_OrderNotes ordn WHERE NoteCode = 'RE' AND ordn.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID) [HubFullReceiptDate],
(SELECT MIN(Notedate) FROM dbo.tagnet_AppointmentSPN_OrderNotes ordn WHERE NoteCode = 'RE' AND ordn.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID) [MerchandiseReceiptDate],
NULL [FirstOfferDate],
CAST(ScheduledFor.EventDate as date) [HubScheduleDate],

FORMAT(ISNULL(ScheduledFor.OverrideWindowStart,ScheduledFor.StartTime), 'hh:mm tt')
+ ' - ' +
FORMAT(ISNULL(ScheduledFor.OverrideWindowEnd,ScheduledFor.EndTime), 'hh:mm tt') [ScheduledTimeFrame/Window],

FORMAT(Orders.DLActualArrive, 'hh:mm tt') [ActualArrivalTime],
CAST(Orders.DLActualArrive as date) [DeliveryDate],
CASE WHEN Orders.DLActualArrive IS NOT NULL THEN 'Y' ELSE 'N' END [Delivered],
CASE WHEN Orders.Orderstate IN (26, 16, 70, 68, 79, 115, 116, 117, 69, 7, 60, 73) THEN 'Y' ELSE 'N' END [Refused/Attempt],
CASE WHEN Orders.OrderState IN (10,50,82) THEN 'Y' ELSE 'N' END [Cancelled],
CASE
WHEN (SELECT COUNT(notecode)
FROM dbo.tagnet_AppointmentSPN_OrderNotes notes
WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND  notecode IN('AC', 'BP', 'CC', 'CI', 'CP','DA','DF','DR',
'DS','NR','OH','OS','QP','RA','SR','SS','ST',
'TB','TS','UP','WD','WI','WS','NC','MB','RH','CR','LS')
) >= 1
THEN 'Y' ELSE 'N' END [DeliveredWithException]

FROM dbo.tagnet_appointmentSPN_Orders Orders

JOIN tagnet_AppointmentSPN_PartnerFreightItems pfi
ON orders.PartnerPrimaryOrderID = pfi.PartnerPrimaryOrderID AND orders.partnerid = pfi.partnerid

INNER JOIN  dbo.tagnet_AppointmentSPN_PartnerOrderHeaders Poh
ON Poh.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID

LEFT JOIN tagnet_AppointmentSPN_ServiceProviders sps
ON sps.ServiceProviderID = orders.ServiceProviderID

LEFT JOIN (SELECT JobRecId, NewOrderStateId, Min(AuditDate) AD
FROM tagnet.audit.SPNOrders
GROUP BY JobRecId, NewOrderStateId) sysad
ON sysad.JobRecId = Orders.JobRecID AND sysad.NewOrderStateId = Orders.OrderState

OUTER APPLY (SELECT TOP 1 DR.EventDate, jr.OverrideWindowStart, jr.OverrideWindowEnd, ew.StartTime, ew.EndTime
            FROM dbo.tagnet_AppointmentDispatchSPN_DailyResources dr,
tagnet_AppointmentDispatchSPN_EventWindows ew,
            dbo.tagnet_AppointmentDispatchSPN_Job2Resource jr
JOIN dbo.tagnet_appointmentSPN_Orders Orders2 on Orders2.JobRecID = jr.JobRecID
            WHERE dr.ResourceID = jr.ResourceID
            AND orders2.JobRecID =jr.JobRecID
AND ew.EventWindowID = dr.EventWindowID
AND orders2.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
AND orders2.jobtype = 'Delivery'
ORDER BY DR.EventDate DESC
            ) ScheduledFor

WHERE
--OrderState IN(5) -- Delivered and Approved
--AND
orders.JobType = 'Delivery'
AND orders.PartnerID = 453
AND orders.ServiceProviderID NOT IN (
    SELECT ServiceProviderID FROM tagnet_AppointmentSPN_ServiceProviders
    WHERE ISNULL(MasterSPCode, '' ) <> ''
)
--AND sysad.AD >= CAST(GETDATE()-30 as date)
--AND sysad.AD < CAST(GETDATE() as date)

AND (Orders.DLActualArrive IS NULL OR YEAR(Orders.DLActualArrive) = YEAR(GETDATE()))
AND YEAR(poh.DateAdded) = YEAR(GETDATE())

--GROUP BY
--orders.PartnerPrimaryOrderID,
--poh.Reference1,
--poh.Reference2,
--orders.OrderStatus,
--orders.ServiceLevel,
--Orders.DLActualArrive


ORDER BY Orders.DLActualArrive

END



  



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
recipients = ['user_17a4fe@example.com','user_03287a@example.com', 'user_17a4fe@example.com']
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