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


summaryname = ('Nestig FragilePAK Report '+ date.today().strftime('%m/%d/%y'))
name = 'Nestig FragilePAK Report'
server = 'masked-server.example.local' 
database = 'tagnet' 
username = 'masked_user' 
password = '********'
sql = '''
SELECT
	orders.partnerprimaryorderid [PRO Number],
	headers.Reference1,
	partners.Partnername [Customer Name],
	orders.OrderStatus [Order Status],
	orders.ServiceLevel [Service Level],
	STUFF(
		(
			SELECT
				REPLICATE(STUFF(sk.Sku, 1, 0, ', '), sk.Quantity)
			FROM
				dbo.tagnet_AppointmentSPN_PartnerFreightItems sk
			WHERE
				sk.PartnerPrimaryOrderID = orders.partnerprimaryorderid FOR xml PATH ('')
		),
		1,
		1,
		''
	) Skus,
	STUFF(
		(
			SELECT
				REPLICATE(STUFF(sk.Description, 1, 0, ', '), sk.Quantity)
			FROM
				dbo.tagnet_AppointmentSPN_PartnerFreightItems sk
			WHERE
				sk.PartnerPrimaryOrderID = orders.partnerprimaryorderid FOR xml PATH ('')
		),
		1,
		1,
		''
	) SkusDescription,
	--pfi.Description [Piece Name],
	--pfi.Quantity [Count],
	headers.shippername [Shipper],
	orders.PUName as [ShipFromName],
	orders.PUAddress1 as [ShipFromAddr],
	orders.PUCity as [ShipFromCity],
	orders.PUState as [ShipFromState],
	orders.PUZipcode as [ShipFromZip],
	--orders.orderstate,
	orders.DLName AS [ShipToName],
	orders.DLAddress1 as [ShipToAddr],
	orders.DLCity AS [ShipToCity],
	orders.DLState AS [ShipToState],
	orders.DLZipcode AS [ShipToZip],
	cast(Headers.DateAdded as date) DateAdded,
	cast(MIN(vp.PUActualArrive) as date) [Pickup],
	cast(onbdate.onb as date) [Onboard],
	cast(MAX(re.notedate) as date) [RE Date],
	cast(MIN(contact1.notedate) as date) [1st Contact],
	--dbo.Parker_GetWeekDayDiff(headers.dateadded ,MIN(contact1.notedate)) [First Contact KPI],
	fa.note [First Availble (FA)],
	x1.x1date,
	d1.d1date,
	(
		SELECT
			cast(MAX(DR.EventDate) as date)
		FROM
			dbo.tagnet_AppointmentDispatchSPN_DailyResources dr,
			dbo.tagnet_AppointmentDispatchSPN_Job2Resource jr
		WHERE
			dr.ResourceID = jr.ResourceID
			AND orders.JobRecID = jr.JobRecID
	) [Scheduled For],
	cast(MAX(orders.DLActualArrive) as date) [Delivered],
	(
		SELECT
			Zone
		FROM
			dbo.tagnet_Geo_Zipcode2Zone AS GeoZ
		WHERE
			GeoZ.Destination_Zipcode = orders.DLZipcode
			AND GeoZ.Origin_Zipcode = orders.PUZipcode
			AND GeoZ.PartnerID = '2'
	) [Zone],
	--dbo.Parker_GetWeekDayDiff(fa.note ,Max(re.notedate)) [First Offer KPI],
	(
		SELECT
			CASE
				WHEN COUNT(notecode) <= 1 THEN 1
				ELSE COUNT(notecode)
			END
		FROM
			dbo.tagnet_AppointmentSPN_OrderNotes notes
		WHERE
			orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID
			AND notecode IN(
				'1C','2C','3C','MC','SI','SO','1T','2T','3T','MT','1F','2F','3F','MF','1L','2L','3L','ML','_1','_2','_3','_4','*1','*2','*3','*4'
			)
	) [Total Contacts],
	FORMAT(
		ISNULL(
			ScheduledFor.OverrideWindowStart,
			ScheduledFor.StartTime
		),
		'hh:mm tt'
	) [TimeWindowStart],
	FORMAT(
		ISNULL(
			ScheduledFor.OverrideWindowEnd,
			ScheduledFor.EndTime
		),'hh:mm tt'	) [TimeWindowEnd],
	format(MAX(orders.DLActualArrive) ,'hh:mm tt'	) [Driver Arival Time],
	format(MAX(orders.DLActualDepart) ,'hh:mm tt'	) [Driver Depart Time]
from
	tagnet_AppointmentSPN_Orders orders
	OUTER APPLY (
		SELECT
			TOP 1 DR.EventDate,
			jr.OverrideWindowStart,
			jr.OverrideWindowEnd,
			ew.StartTime,
			ew.EndTime
		FROM
			dbo.tagnet_AppointmentDispatchSPN_DailyResources dr,
			tagnet_AppointmentDispatchSPN_EventWindows ew,
			dbo.tagnet_AppointmentDispatchSPN_Job2Resource jr
			JOIN dbo.tagnet_appointmentSPN_Orders Orders2 on Orders2.JobRecID = jr.JobRecID
		WHERE
			ORDERS2.PARTNERid = ORDERS.PARTNERID
			AND orders2.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
			AND dr.ResourceID = jr.ResourceID
			AND orders2.JobRecID = jr.JobRecID
			AND ew.EventWindowID = dr.EventWindowID
			AND orders2.jobtype = 'Delivery'
		ORDER BY
			DR.EventDate DESC
	) ScheduledFor
	outer apply (
		select
			top 1 substring(ordn.note, 23, 11) note
		from
			dbo.tagnet_appointmentSPN_ordernotes ordn
		where
			ordn.partnerid = orders.PartnerID
			and ordn.partnerprimaryorderId = orders.partnerprimaryorderID
			and username in ('TAGNET')
			and ordn.notecode = 'FA' --and
		ORDER BY
			ordn.notedate
	) fa
	LEFT JOIN (
		SELECT
			PartnerPrimaryOrderID,
			NoteCode,
			NoteDate
		FROM
			dbo.tagnet_AppointmentSPN_OrderNotes
		WHERE
			Notecode IN (
				'1C','2C','3C','MC','SI','SO','1T','2T','3T','MT','1F','2F','3F','MF','1L','2L','3L','ML','_1','_2','_3','_4','*1','*2','*3','*4'
			)
	) as contact1 ON contact1.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
	LEFT JOIN (
		SELECT
			PartnerPrimaryOrderID,
			NoteCode,
			NoteDate
		FROM
			dbo.tagnet_AppointmentSPN_OrderNotes
		WHERE
			Notecode = 'RE'
	) re ON re.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
	LEFT JOIN(
		SELECT
			PartnerPrimaryOrderID,
			puzipcode,
			dlactualarrive,
			PUActualArrive
		FROM
			dbo.tagnet_appointmentSPN_Orders
		WHERE
			jobtype = 'vendor_pickup'
			AND OrderState NOT IN (10, 50, 82)
	) vp ON vp.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
	left JOIN dbo.tagnet_appointmentSPN_partners partners ON orders.partnerid = partners.partnerid
	left JOIN dbo.tagnet_appointmentSPN_partnerorderheaders headers ON orders.partnerprimaryorderid = headers.partnerprimaryorderid
	left JOIN tagnet_AppointmentSPN_PartnerFreightItems pfi ON orders.PartnerPrimaryOrderID = pfi.PartnerPrimaryOrderID
	AND orders.partnerid = pfi.partnerid
	OUTER APPLY(
		SELECT
			MIN(ome.movementdate) onb
		FROM
			dbo.tagnet_AppointmentSPN_OrderMovementEvents ome
			JOIN dbo.tagnet_appointmentSPN_Orders ord ON ome.JobRecID = ord.JobRecID
		WHERE
			ORD.PARTNERID = ORDERS.PARTNERID
			AND ord.partnerprimaryorderid = Orders.partnerprimaryorderid
			AND MovementFacilityId NOT IN(
				'ASN','NC012','IL012','WA029','DDDC','WDDC','WCDC','ACKTX','CA043','CO007','LVSAC','NC011','NJ008','SCDCH','SCDCO','SCDDP','SCDDV','SCDPT'
			)
			AND MovementCode IN ('SetOnboardScan', 'SetTruckLoad', 'SetTruckUnload')
		GROUP BY
			partnerprimaryorderid
	) Onbdate
	outer apply(
		SELECT
			top 1 pme.OccurredDate x1date
		FROM
			dbo.tagnet_AppointmentSPN_PartnerMovementEvents pme
		WHERE
			PartnerID = 1072
			AND EventCode = 'X1'
			and pme.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
		order by
			pme.OccurredDate desc
	) x1
	outer apply(
		SELECT
			top 1 pme.OccurredDate d1date
		FROM
			dbo.tagnet_AppointmentSPN_PartnerMovementEvents pme
		WHERE
			PartnerID = 1072
			AND EventCode = 'D1'
			and pme.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
		order by
			pme.OccurredDate desc
	) d1
where
	--orders.orderstate in (5)
	orders.PartnerID in (1072) --and headers.DateAdded >= getdate()-60
	--and headers.dateadded < getdate()
	--and orders.DLActualArrive is not null
	and orders.jobtype in ('Delivery') --and orders.PartnerPrimaryOrderID in ('725U1824660')
	and orders.OrderState NOT IN (10, 50, 9, 7, 26, 82, 73, 13, 26, 54, 16) --and orders.ServiceLevel = 'Threshold'
	AND BusinessTypeId IS NULL
group by
	orders.partnerprimaryorderid,
	headers.Reference1,
	partners.Partnername,
	orders.OrderStatus,
	orders.ServiceLevel,
	--pfi.sku,
	-- pfi.Description ,
	-- pfi.Quantity ,
	headers.shippername,
	orders.PUName,
	orders.PUAddress1,
	orders.PUCity,
	orders.PUState,
	orders.PUZipcode,
	orders.DLName,
	x1.x1date,
	d1.d1date,
	orders.DLAddress1,
	onbdate.onb,
	orders.DLCity,
	orders.DLState,
	orders.DLZipcode,
	Headers.DateAdded,
	fa.note,
	--orders.orderstate,
	orders.JobRecID,
	ScheduledFor.OverrideWindowStart,
	ScheduledFor.OverrideWindowEnd,
	ScheduledFor.StartTime,
	scheduledfor.EndTime --order by DateAdded desc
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
recipients = ['user_2cfee8@example.com']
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