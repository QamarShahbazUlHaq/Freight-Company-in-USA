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


summaryname = ('Arteriors  FragilePAK Monthly Report '+ date.today().strftime('%m/%d/%y'))
name = 'Arteriors  FragilePAK Monthly Report'
server = 'masked-server.example.local' 
database = 'tagnet' 
username = 'masked_user' 
password = '********'
DeliveredSql = ''' 
		-- This Second Query will provide Delievered Orders in last 10 days 
		SELECT orders.partnerprimaryorderid [PRO Number]
			,headers.Reference1
			,partners.Partnername [Customer Name]
			,orders.OrderStatus [Order Status]
			,orders.ServiceLevel [Service Level]
			,STUFF((
					SELECT REPLICATE(STUFF(sk.Sku, 1, 0, ', '), sk.Quantity)
					FROM dbo.tagnet_AppointmentSPN_PartnerFreightItems sk
					WHERE sk.PartnerPrimaryOrderID = orders.partnerprimaryorderid
					FOR XML PATH('')
					), 1, 1, '') Skus
			,headers.shippername [Shipper]
			,orders.PUName AS [ShipFromName]
			,orders.PUAddress1 AS [ShipFromAddr]
			,orders.PUCity AS [ShipFromCity]
			,orders.PUState AS [ShipFromState]
			,orders.PUZipcode AS [ShipFromZip]
			,orders.DLName AS [ShipToName]
			,orders.DLAddress1 AS [ShipToAddr]
			,orders.DLCity AS [ShipToCity]
			,orders.DLState AS [ShipToState]
			,orders.DLZipcode AS [ShipToZip]
			,cast(Headers.DateAdded AS DATE) DateAdded
			,cast(MIN(vp.PUActualArrive) AS DATE) [Pickup]
			,cast(onbdate.onb AS DATE) [Onboard]
			,cast(MAX(re.notedate) AS DATE) [RE Date]
			,cast(MIN(contact1.notedate) AS DATE) [1st Contact]
			,fa.note [First Availble (FA)]
			,x1.x1date
			,d1.d1date
			,(
				SELECT cast(MAX(DR.EventDate) AS DATE)
				FROM dbo.tagnet_AppointmentDispatchSPN_DailyResources dr
					,dbo.tagnet_AppointmentDispatchSPN_Job2Resource jr
				WHERE dr.ResourceID = jr.ResourceID
					AND orders.JobRecID = jr.JobRecID
				) [Scheduled For]
			,cast(MAX(orders.DLActualArrive) AS DATE) [Delivered]
			,(
				SELECT Zone
				FROM dbo.tagnet_Geo_Zipcode2Zone AS GeoZ
				WHERE GeoZ.Destination_Zipcode = orders.DLZipcode
					AND GeoZ.Origin_Zipcode = orders.PUZipcode
					AND GeoZ.PartnerID = '2'
				) [Zone]
			,(
				SELECT CASE 
						WHEN COUNT(notecode) <= 1
							THEN 1
						ELSE COUNT(notecode)
						END
				FROM dbo.tagnet_AppointmentSPN_OrderNotes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode IN (
						'1C','2C','3C','MC','SI','SO','1T','2T','3T','MT','1F','2F','3F','MF','1L','2L','3L','ML','_1','_2','_3','_4','*1','*2','*3','*4'
						)
				) [Total Contacts]
			,FORMAT(ISNULL(ScheduledFor.OverrideWindowStart, ScheduledFor.StartTime), 'hh:mm tt') [TimeWindowStart]
			,FORMAT(ISNULL(ScheduledFor.OverrideWindowEnd, ScheduledFor.EndTime), 'hh:mm tt') [TimeWindowEnd]
		FROM tagnet_AppointmentSPN_Orders orders
		OUTER APPLY (
			SELECT TOP 1 DR.EventDate
				,jr.OverrideWindowStart
				,jr.OverrideWindowEnd
				,ew.StartTime
				,ew.EndTime
			FROM dbo.tagnet_AppointmentDispatchSPN_DailyResources dr
				,tagnet_AppointmentDispatchSPN_EventWindows ew
				,dbo.tagnet_AppointmentDispatchSPN_Job2Resource jr
			JOIN dbo.tagnet_appointmentSPN_Orders Orders2 ON Orders2.JobRecID = jr.JobRecID
			WHERE ORDERS2.PARTNERid = ORDERS.PARTNERID
				AND orders2.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
				AND dr.ResourceID = jr.ResourceID
				AND orders2.JobRecID = jr.JobRecID
				AND ew.EventWindowID = dr.EventWindowID
				AND orders2.jobtype = 'Delivery'
			ORDER BY DR.EventDate DESC
			) ScheduledFor
		OUTER APPLY (
			SELECT TOP 1 substring(ordn.note, 23, 11) note
			FROM dbo.tagnet_appointmentSPN_ordernotes ordn
			WHERE ordn.partnerid = orders.PartnerID
				AND ordn.partnerprimaryorderId = orders.partnerprimaryorderID
				AND username IN ('TAGNET')
				AND ordn.notecode = 'FA'
			--and
			ORDER BY ordn.notedate
			) fa
		LEFT JOIN (
			SELECT PartnerPrimaryOrderID
				,NoteCode
				,NoteDate
			FROM dbo.tagnet_AppointmentSPN_OrderNotes
			WHERE Notecode IN (
					'1C','2C','3C','MC','SI','SO','1T','2T','3T','MT','1F','2F','3F','MF','1L','2L','3L','ML','_1','_2','_3','_4','*1','*2','*3','*4'
					)
			) AS contact1 ON contact1.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
		LEFT JOIN (
			SELECT PartnerPrimaryOrderID
				,NoteCode
				,NoteDate
			FROM dbo.tagnet_AppointmentSPN_OrderNotes
			WHERE Notecode = 'RE'
			) re ON re.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
		LEFT JOIN (
			SELECT PartnerPrimaryOrderID
				,puzipcode
				,dlactualarrive
				,PUActualArrive
			FROM dbo.tagnet_appointmentSPN_Orders
			WHERE jobtype = 'vendor_pickup'
				AND OrderState NOT IN (
					10,50,82)
			) vp ON vp.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
		LEFT JOIN dbo.tagnet_appointmentSPN_partners partners ON orders.partnerid = partners.partnerid
		LEFT JOIN dbo.tagnet_appointmentSPN_partnerorderheaders headers ON orders.partnerprimaryorderid = headers.partnerprimaryorderid
		LEFT JOIN tagnet_AppointmentSPN_PartnerFreightItems pfi ON orders.PartnerPrimaryOrderID = pfi.PartnerPrimaryOrderID
			AND orders.partnerid = pfi.partnerid
		OUTER APPLY (
			SELECT MIN(ome.movementdate) onb
			FROM dbo.tagnet_AppointmentSPN_OrderMovementEvents ome
			JOIN dbo.tagnet_appointmentSPN_Orders ord ON ome.JobRecID = ord.JobRecID
			WHERE ORD.PARTNERID = ORDERS.PARTNERID
				AND ord.partnerprimaryorderid = Orders.partnerprimaryorderid
				AND MovementFacilityId NOT IN ('ASN','NC012','IL012','WA029','DDDC','WDDC','WCDC','ACKTX','CA043','CO007','LVSAC','NC011','NJ008','SCDCH','SCDCO','SCDDP','SCDDV','SCDPT'
					)
				AND MovementCode IN (
					'SetOnboardScan'
					,'SetTruckLoad'
					,'SetTruckUnload'
					)
			GROUP BY partnerprimaryorderid
			) Onbdate
		OUTER APPLY (
			SELECT TOP 1 pme.OccurredDate x1date
			FROM dbo.tagnet_AppointmentSPN_PartnerMovementEvents pme
			WHERE PartnerID IN ('1097')
				AND EventCode = 'X1'
				AND pme.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
			ORDER BY pme.OccurredDate DESC
			) x1
		OUTER APPLY (
			SELECT TOP 1 pme.OccurredDate d1date
			FROM dbo.tagnet_AppointmentSPN_PartnerMovementEvents pme
			WHERE PartnerID IN ('1097')
				AND EventCode = 'D1'
				AND pme.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
			ORDER BY pme.OccurredDate DESC
			) d1
		WHERE orders.PartnerID IN ('1097')
			AND orders.jobtype IN ('Delivery')
			AND orders.OrderState NOT IN (10,50,9,7,26,82,73,13,26,54,16)
			AND BusinessTypeId IS NULL
			AND CAST(orders.DLActualArrive AS date) 
			BETWEEN   -- Previous month's first and last date 
            DATEFROMPARTS(YEAR(DATEADD(MONTH, -1, GETDATE())),MONTH(DATEADD(MONTH, -1, GETDATE())),1)  
                AND   EOMONTH(GETDATE(), -1) 
             
             GROUP BY orders.partnerprimaryorderid
			,headers.Reference1
			,partners.Partnername
			,orders.OrderStatus
			,orders.ServiceLevel
			,headers.shippername
			,orders.PUName
			,orders.PUAddress1
			,orders.PUCity
			,orders.PUState
			,orders.PUZipcode
			,orders.DLName
			,x1.x1date
			,d1.d1date
			,orders.DLAddress1
			,onbdate.onb
			,orders.DLCity
			,orders.DLState
			,orders.DLZipcode
			,Headers.DateAdded
			,fa.note
			,orders.JobRecID
			,ScheduledFor.OverrideWindowStart
			,ScheduledFor.OverrideWindowEnd
			,ScheduledFor.StartTime
			,scheduledfor.EndTime;
 
 
     '''



InTransitSql = '''

		-- This query will provide all In Transit or New orders 
		SELECT orders.partnerprimaryorderid [PRO Number]
			,headers.Reference1
			,partners.Partnername [Customer Name]
			,orders.OrderStatus [Order Status]
			,orders.ServiceLevel [Service Level]
			,STUFF((
					SELECT REPLICATE(STUFF(sk.Sku, 1, 0, ', '), sk.Quantity)
					FROM dbo.tagnet_AppointmentSPN_PartnerFreightItems sk
					WHERE sk.PartnerPrimaryOrderID = orders.partnerprimaryorderid
					FOR XML PATH('')
					), 1, 1, '') Skus
			,headers.shippername [Shipper]
			,orders.PUName AS [ShipFromName]
			,orders.PUAddress1 AS [ShipFromAddr]
			,orders.PUCity AS [ShipFromCity]
			,orders.PUState AS [ShipFromState]
			,orders.PUZipcode AS [ShipFromZip]
			,orders.DLName AS [ShipToName]
			,orders.DLAddress1 AS [ShipToAddr]
			,orders.DLCity AS [ShipToCity]
			,orders.DLState AS [ShipToState]
			,orders.DLZipcode AS [ShipToZip]
			,cast(Headers.DateAdded AS DATE) DateAdded
			,cast(MIN(vp.PUActualArrive) AS DATE) [Pickup]
			,cast(onbdate.onb AS DATE) [Onboard]
			,cast(MAX(re.notedate) AS DATE) [RE Date]
			,cast(MIN(contact1.notedate) AS DATE) [1st Contact]
			,fa.note [First Availble (FA)]
			,x1.x1date
			,d1.d1date
			,(
				SELECT cast(MAX(DR.EventDate) AS DATE)
				FROM dbo.tagnet_AppointmentDispatchSPN_DailyResources dr
					,dbo.tagnet_AppointmentDispatchSPN_Job2Resource jr
				WHERE dr.ResourceID = jr.ResourceID
					AND orders.JobRecID = jr.JobRecID
				) [Scheduled For]
			,cast(MAX(orders.DLActualArrive) AS DATE) [Delivered]
			,(
				SELECT Zone
				FROM dbo.tagnet_Geo_Zipcode2Zone AS GeoZ
				WHERE GeoZ.Destination_Zipcode = orders.DLZipcode
					AND GeoZ.Origin_Zipcode = orders.PUZipcode
					AND GeoZ.PartnerID = '2'
				) [Zone]
			,(
				SELECT CASE 
						WHEN COUNT(notecode) <= 1
							THEN 1
						ELSE COUNT(notecode)
						END
				FROM dbo.tagnet_AppointmentSPN_OrderNotes notes
				WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
					AND notecode IN (
						'1C','2C','3C','MC','SI','SO','1T','2T','3T','MT','1F','2F','3F','MF','1L','2L','3L','ML','_1','_2','_3','_4','*1','*2','*3','*4'
						)
				) [Total Contacts]
			,FORMAT(ISNULL(ScheduledFor.OverrideWindowStart, ScheduledFor.StartTime), 'hh:mm tt') [TimeWindowStart]
			,FORMAT(ISNULL(ScheduledFor.OverrideWindowEnd, ScheduledFor.EndTime), 'hh:mm tt') [TimeWindowEnd]
		FROM 
		(
			select * 
			from 
			(
				SELECT *,row_number () OVER (PARTITION BY partnerprimaryorderid order by CREATEDDATE DESC) r
					FROM tagnet_AppointmentSPN_Orders delivery 
					WHERE CreatedDate >= '2025-01-01'
					and PartnerID in (1097)
					AND ISNULL(BillingStatusCode, '') = ''
					AND delivery.orderstate NOT IN (10,50,82,5)
			) O 
			where r=1
		) orders
		OUTER APPLY (
			SELECT TOP 1 DR.EventDate
				,jr.OverrideWindowStart
				,jr.OverrideWindowEnd
				,ew.StartTime
				,ew.EndTime
			FROM dbo.tagnet_AppointmentDispatchSPN_DailyResources dr
				,tagnet_AppointmentDispatchSPN_EventWindows ew
				,dbo.tagnet_AppointmentDispatchSPN_Job2Resource jr
			JOIN dbo.tagnet_appointmentSPN_Orders Orders2 ON Orders2.JobRecID = jr.JobRecID
			WHERE ORDERS2.PARTNERid = ORDERS.PARTNERID
				AND orders2.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
				AND dr.ResourceID = jr.ResourceID
				AND orders2.JobRecID = jr.JobRecID
				AND ew.EventWindowID = dr.EventWindowID
				AND orders2.jobtype = 'Delivery'
			ORDER BY DR.EventDate DESC
			) ScheduledFor
		OUTER APPLY (
			SELECT TOP 1 substring(ordn.note, 23, 11) note
			FROM dbo.tagnet_appointmentSPN_ordernotes ordn
			WHERE ordn.partnerid = orders.PartnerID
				AND ordn.partnerprimaryorderId = orders.partnerprimaryorderID
				AND username IN ('TAGNET')
				AND ordn.notecode = 'FA'
			--and
			ORDER BY ordn.notedate
			) fa
		LEFT JOIN (
			SELECT PartnerPrimaryOrderID
				,NoteCode
				,NoteDate
			FROM dbo.tagnet_AppointmentSPN_OrderNotes
			WHERE Notecode IN (
					'1C','2C','3C','MC','SI','SO','1T','2T','3T','MT','1F','2F','3F','MF','1L','2L','3L','ML','_1','_2','_3','_4','*1','*2','*3','*4'
					)
			) AS contact1 ON contact1.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
		LEFT JOIN (
			SELECT PartnerPrimaryOrderID
				,NoteCode
				,NoteDate
			FROM dbo.tagnet_AppointmentSPN_OrderNotes
			WHERE Notecode = 'RE'
			) re ON re.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
		LEFT JOIN (
			SELECT PartnerPrimaryOrderID
				,puzipcode
				,dlactualarrive
				,PUActualArrive
			FROM dbo.tagnet_appointmentSPN_Orders
			WHERE jobtype = 'vendor_pickup'
				AND OrderState NOT IN (
					10,50,82)
			) vp ON vp.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
		LEFT JOIN dbo.tagnet_appointmentSPN_partners partners ON orders.partnerid = partners.partnerid
		LEFT JOIN dbo.tagnet_appointmentSPN_partnerorderheaders headers ON orders.partnerprimaryorderid = headers.partnerprimaryorderid
		LEFT JOIN tagnet_AppointmentSPN_PartnerFreightItems pfi ON orders.PartnerPrimaryOrderID = pfi.PartnerPrimaryOrderID
			AND orders.partnerid = pfi.partnerid
		OUTER APPLY (
			SELECT MIN(ome.movementdate) onb
			FROM dbo.tagnet_AppointmentSPN_OrderMovementEvents ome
			JOIN dbo.tagnet_appointmentSPN_Orders ord ON ome.JobRecID = ord.JobRecID
			WHERE ORD.PARTNERID = ORDERS.PARTNERID
				AND ord.partnerprimaryorderid = Orders.partnerprimaryorderid
				AND MovementFacilityId NOT IN ('ASN','NC012','IL012','WA029','DDDC','WDDC','WCDC','ACKTX','CA043','CO007','LVSAC','NC011','NJ008','SCDCH','SCDCO','SCDDP','SCDDV','SCDPT'
					)
				AND MovementCode IN (
					'SetOnboardScan'
					,'SetTruckLoad'
					,'SetTruckUnload'
					)
			GROUP BY partnerprimaryorderid
			) Onbdate
		OUTER APPLY (
			SELECT TOP 1 pme.OccurredDate x1date
			FROM dbo.tagnet_AppointmentSPN_PartnerMovementEvents pme
			WHERE PartnerID IN ('1097')
				AND EventCode = 'X1'
				AND pme.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
			ORDER BY pme.OccurredDate DESC
			) x1
		OUTER APPLY (
			SELECT TOP 1 pme.OccurredDate d1date
			FROM dbo.tagnet_AppointmentSPN_PartnerMovementEvents pme
			WHERE PartnerID IN ('1097')
				AND EventCode = 'D1'
				AND pme.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
			ORDER BY pme.OccurredDate DESC
			) d1
		GROUP BY orders.partnerprimaryorderid
			,headers.Reference1
			,partners.Partnername
			,orders.OrderStatus
			,orders.ServiceLevel
			,headers.shippername
			,orders.PUName
			,orders.PUAddress1
			,orders.PUCity
			,orders.PUState
			,orders.PUZipcode
			,orders.DLName
			,x1.x1date
			,d1.d1date
			,orders.DLAddress1
			,onbdate.onb
			,orders.DLCity
			,orders.DLState
			,orders.DLZipcode
			,Headers.DateAdded
			,fa.note
			,orders.JobRecID
			,ScheduledFor.OverrideWindowStart
			,ScheduledFor.OverrideWindowEnd
			,ScheduledFor.StartTime
			,scheduledfor.EndTime;

 
     '''

csvfile = 'E:\\Python code\\files\\'+name+'.csv'
csvfile2 = 'E:\\Python code\\files\\'+name+'2.csv'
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
#recipients =['user_408400@example.com']
recipients =['user_2cfee8@example.com','user_a63e3c@example.com', 'user_821fd2@example.com','user_e5c5aa@example.com','user_0dd3e3@example.com','user_408400@example.com']
subject = summaryname

def StoredProcedure2Csv():

	cnxn = pyodbc.connect('DRIVER={ODBC Driver 17 for SQL Server};SERVER='+server+';DATABASE='+database+';UID='+username+';PWD='+ password)
    #Delivered
	cursor = cnxn.cursor()
	cursor.execute(DeliveredSql) 
	columns = [column[0] for column in cursor.description]
	rows = cursor.fetchall()
	cursor.close()
	my_file = open(csvfile, 'wb')
	wr = csv.writer(my_file)
	wr.writerow(columns)
	for row in rows:
		wr.writerow(row)

    #InTransit 
	cursor = cnxn.cursor()
	cursor.execute(InTransitSql) 
	columns = [column[0] for column in cursor.description]
	rows = cursor.fetchall()
	cursor.close()
	my_file = open(csvfile2, 'wb')
	wr = csv.writer(my_file)
	wr.writerow(columns)

	for row in rows:
		wr.writerow(row)


def ExcelTabs():
    workbook  = xlsxwriter.Workbook(excelfile)
    workbook.close()

    writer = pd.ExcelWriter(
        excelfile,
        engine='xlsxwriter',
        datetime_format='mm/dd/yyyy hh:mm:ss',
        date_format='mm/dd/yyyy')
    workbook = writer.book
    #Delievered
    df = pd.read_csv(csvfile, encoding='utf-8')
    df['DateAdded'] = pd.to_datetime(df['DateAdded'], errors='coerce')
    df['Pickup'] = pd.to_datetime(df['Pickup'], errors='coerce')
    df['Onboard'] = pd.to_datetime(df['Onboard'], errors='coerce')
    df['RE Date'] = pd.to_datetime(df['RE Date'], errors='coerce')
    df['1st Contact'] = pd.to_datetime(df['1st Contact'], errors='coerce')
    df['First Availble (FA)'] = pd.to_datetime(df['First Availble (FA)'], errors='coerce')
    df['x1date'] = pd.to_datetime(df['x1date'], errors='coerce')
    df['d1date'] = pd.to_datetime(df['d1date'], errors='coerce')
    df['Delivered'] = pd.to_datetime(df['Delivered'], errors='coerce')
    df['Scheduled For'] = pd.to_datetime(df['Scheduled For'], errors='coerce')
    df.to_excel(writer, sheet_name='Delievered', index=False, encoding='utf-8')
    w0 = writer.sheets['Delievered']
    w0.set_column('A:B', 21)
    w0.set_column('C:D', 14)
    w0.set_column('E:AF', 21)
    w0.set_column('R:AA', 21, format6)

    #InTransit
    df = pd.read_csv(csvfile2, encoding='utf-8')
    df['DateAdded'] = pd.to_datetime(df['DateAdded'], errors='coerce')
    df['Pickup'] = pd.to_datetime(df['Pickup'], errors='coerce')
    df['Onboard'] = pd.to_datetime(df['Onboard'], errors='coerce')
    df['RE Date'] = pd.to_datetime(df['RE Date'], errors='coerce')
    df['1st Contact'] = pd.to_datetime(df['1st Contact'], errors='coerce')
    df['First Availble (FA)'] = pd.to_datetime(df['First Availble (FA)'], errors='coerce')
    df['x1date'] = pd.to_datetime(df['x1date'], errors='coerce')
    df['d1date'] = pd.to_datetime(df['d1date'], errors='coerce')
    df['Delivered'] = pd.to_datetime(df['Delivered'], errors='coerce')
    df['Scheduled For'] = pd.to_datetime(df['Scheduled For'], errors='coerce')
    df.to_excel(writer, sheet_name='InTransit', index=False, encoding='utf-8')
    w0 = writer.sheets['InTransit']
    w0.set_column('A:B', 21)
    w0.set_column('C:D', 14)
    w0.set_column('E:AF', 21)
    w0.set_column('R:AA', 21, format6)
 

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
