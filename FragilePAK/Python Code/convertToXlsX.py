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

# Tagnet
tagserver = 'masked-server.example.local' 
tagdatabase = 'tagnet' 
tagusername = 'masked_user' 
tagpassword = '********'
 
sql = '''
SET NOCOUNT ON;


  DROP TABLE
IF EXISTS #Orders;

select *
into     #orders  
from 
(
	select orders.* ,row_number()OVER(partition by orders.partnerprimaryorderid order by orders.CreatedDate desc ) r
	from tagnet_AppointmentSPN_Orders orders
	where orders.ServiceLevel  like '3 Per%'
)X 	where r=1;


SELECT O.partnerprimaryorderid [PRO Number]
 			,O.ServiceLevel [Service Level]
			,O.PartnerID as [Partner ID]
			,partners.Partnername [Partner Name]
			,O.OrderStatus [Order Status]
			,headers.shippername [Shipper]
			,O.ServiceProviderID 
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
			,MAX(fa.note) [First Availble (FA)]
			,(
				SELECT cast(MAX(DR.EventDate) AS DATE)
				FROM dbo.tagnet_AppointmentDispatchSPN_DailyResources dr
					,dbo.tagnet_AppointmentDispatchSPN_Job2Resource jr
				WHERE dr.ResourceID = jr.ResourceID
					AND O.JobRecID = jr.JobRecID
				) [Scheduled For]
			,cast(MAX(orders.DLActualArrive) AS DATE) [Delivered]
				,pfi.QuantityOnboarded Pieces
				,pfi.Weight Weight
				,pfi.Qbft CubicFeet
FROM #orders O 
left join dbo.tagnet_appointmentSPN_Orders orders
	on O.PartnerPrimaryOrderID=orders.PartnerPrimaryOrderID
	and orders.JobType='DELIVERY'
LEFT JOIN 
(
	SELECT partnerprimaryorderid
		,SUM(QuantityOnboarded) QuantityOnboarded
		,SUM(Weight) Weight
		,SUM(Qbft) Qbft
	FROM tagnet_AppointmentSPN_PartnerFreightItems
	GROUP BY partnerprimaryorderid
) pfi 
	ON pfi.PartnerPrimaryOrderID = O.PartnerPrimaryOrderID
OUTER APPLY (
	SELECT TOP 1 DR.EventDate
		,jr.OverrideWindowStart
		,jr.OverrideWindowEnd
		,ew.StartTime
		,ew.EndTime
	FROM dbo.tagnet_AppointmentDispatchSPN_DailyResources dr
		,tagnet_AppointmentDispatchSPN_EventWindows ew
		,dbo.tagnet_AppointmentDispatchSPN_Job2Resource jr
	JOIN #Orders Orders2 ON Orders2.JobRecID = jr.JobRecID
	WHERE ORDERS2.PARTNERid = O.PARTNERID
		AND orders2.PartnerPrimaryOrderID = O.PartnerPrimaryOrderID
		AND dr.ResourceID = jr.ResourceID
		AND orders2.JobRecID = jr.JobRecID
		AND ew.EventWindowID = dr.EventWindowID
		AND orders2.jobtype = 'Delivery'
	ORDER BY DR.EventDate DESC
	) ScheduledFor
OUTER APPLY (
	SELECT TOP 1 substring(ordn.note, 23, 11) note
	FROM dbo.tagnet_appointmentSPN_ordernotes ordn
	WHERE ordn.partnerid = O.PartnerID
		AND ordn.partnerprimaryorderId = O.partnerprimaryorderID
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
	) AS contact1 ON contact1.PartnerPrimaryOrderID = O.PartnerPrimaryOrderID
LEFT JOIN (
	SELECT PartnerPrimaryOrderID
		,NoteCode
		,NoteDate
	FROM dbo.tagnet_AppointmentSPN_OrderNotes
	WHERE Notecode = 'RE'
	) re ON re.PartnerPrimaryOrderID = O.PartnerPrimaryOrderID
LEFT JOIN (
	SELECT PartnerPrimaryOrderID
		,puzipcode
		,dlactualarrive
		,PUActualArrive
	FROM dbo.tagnet_appointmentSPN_Orders
	WHERE jobtype = 'vendor_pickup'
		AND OrderState NOT IN (
			10,50,82)
	) vp ON vp.PartnerPrimaryOrderID = O.PartnerPrimaryOrderID
LEFT JOIN dbo.tagnet_appointmentSPN_partners partners 
	ON O.partnerid = partners.partnerid
LEFT JOIN dbo.tagnet_appointmentSPN_partnerorderheaders headers 
	ON O.partnerprimaryorderid = headers.partnerprimaryorderid
OUTER APPLY 
(
	SELECT MIN(ome.movementdate) onb
	FROM dbo.tagnet_AppointmentSPN_OrderMovementEvents ome
	JOIN dbo.tagnet_appointmentSPN_Orders ord ON ome.JobRecID = ord.JobRecID
	WHERE ORD.PARTNERID = O.PARTNERID
		AND ord.partnerprimaryorderid = O.partnerprimaryorderid
		AND MovementFacilityId NOT IN ('ASN','NC012','IL012','WA029','DDDC','WDDC','WCDC','ACKTX','CA043','CO007','LVSAC','NC011','NJ008','SCDCH','SCDCO','SCDDP','SCDDV','SCDPT'
			)
		AND MovementCode IN (
			'SetOnboardScan'
			,'SetTruckLoad'
			,'SetTruckUnload'
			)
	GROUP BY partnerprimaryorderid
	) Onbdate
GROUP BY O.partnerprimaryorderid  
 	,O.ServiceLevel  
	,O.PartnerID  
	,partners.Partnername 
	,O.OrderStatus  
	,headers.shippername  
	,O.ServiceProviderID 
	,orders.PUName
	,orders.PUAddress1
	,orders.PUCity
	,orders.PUState
	,orders.PUZipcode
	,orders.DLName
	,orders.DLAddress1
	,onbdate.onb
	,orders.DLCity
	,orders.DLState
	,orders.DLZipcode
	,Headers.DateAdded
	,O.JobRecID
	,ScheduledFor.OverrideWindowStart
	,ScheduledFor.OverrideWindowEnd
	,ScheduledFor.StartTime
	,scheduledfor.EndTime
	,pfi.QuantityOnboarded 
	,pfi.Weight 
	,pfi.Qbft 
	order by o.partnerprimaryorderid ;

 
'''
sqlprocedure = '3Person_Service_Report'
# Files
csvfile = 'E:\\Python code\\files\\'+sqlprocedure+'.csv'
excelfile = 'E:\\Python code\\files\\'+sqlprocedure+'.xlsx'

#Date Variables 
today = date.today()
yesterday = today - timedelta(days=1)
eightdaysago = yesterday - timedelta(days=6)

# Email Info
smtp = 'smtp-relay.example.com'
port = 25
fromaddr = 'user_b3a797@example.com'
#recipients = ['user_17a4fe@example.com', 'user_cab8ed@example.com','user_3d5382@example.com']
recipients = ['user_408400@example.com','user_3d5382@example.com','user_dc3ab7@example.com']
subject = "3 Person Service Report  "+ yesterday.strftime('%m/%d/%y')

tabname = "3PersonService"
body = "Hello,\n\n Attached is the report containing details of all the 3 Person service Orders.\n\n Thank you!"
attachmentname = subject+'.xlsx'

class TagnetData:
	def __init__(self, server, database, username, password, sqlprocedure,params):
		self.server = server
		self.database = database
		self.username = username
		self.password = password
		self.sqlprocedure = sqlprocedure
		self.params = params

	def StoredProcedure2Csv(self):
		cnxn = pyodbc.connect('DRIVER={ODBC Driver 17 for SQL Server};SERVER=' +
			self.server + ';DATABASE=' + self.database + ';UID=' + self.username + ';PWD=' + self.password)
		cursor = cnxn.cursor()
		cursor.execute(sql) 
		print(cursor.description)
		columns = [column[0] for column in cursor.description]
		rows = cursor.fetchall()
		cursor.close()

		my_file = open(csvfile, 'wb')
		wr = csv.writer(my_file, dialect='excel')
		wr.writerow(columns)

		if not rows:
			sys.exit()
		else:
			for row in rows:
				wr.writerow(row)

		return csvfile

class Email:
	def __init__(self, smtp, port, fromaddr , recipients , subject , body , attachmentname):
		self.smtp = smtp
		self.port = port
		self.fromaddr = fromaddr
		self.recipients = recipients
		self.subject = subject
		self.body = body
		self.attachmentname = attachmentname

	def Email_data(self):
		msg = MIMEMultipart()
		msg['From'] = fromaddr
		msg['To'] = ', '.join(recipients)
		msg['Subject'] = subject
		part = MIMEBase('application', 'octet-stream')
		part.set_payload(open(excelfile, 'rb').read())
		encoders.encode_base64(part)
		part.add_header('Content-Disposition', 'attachment; filename='+attachmentname)
		msg.attach(part)
		msg.attach(MIMEText(body, 'plain'))
		server = smtplib.SMTP(smtp, port)
		text = msg.as_string()
		server.sendmail(fromaddr, recipients, text)
		server.quit()

class XlsxWriter:
	def __init__(self, csvfile, excelfile):
		self.csvfile = csvfile
		self.excelfile = excelfile

	def Excel(self):
		workbook  = xlsxwriter.Workbook(excelfile)
		workbook.close()
		writer = pd.ExcelWriter(excelfile, engine='xlsxwriter', datetime_format='mm/dd/yyyy hh:mm:ss', date_format='mm/dd/yyyy')
		workbook = writer.book

		format1 = workbook.add_format({'num_format': '0.00', 'bold': False})
		format2 = workbook.add_format({'num_format': 'mm/dd/yyyy'})
		format3 = workbook.add_format({'num_format': '#,##0', 'bold': True, 'align': 'center', 'border':False})
		format4 = workbook.add_format({'num_format': '0', 'bold': False})
		format5 = workbook.add_format({'num_format': '$#,##0.00', 'bold': False})
		# u TO x IS NOT DOLLARS JUST NUMBER 
		df = pd.read_csv(csvfile, encoding='utf-8')
		df.to_excel(writer, sheet_name=tabname, index=False, header=False, startrow=1)

		#Excel Formatting
		worksheet = writer.sheets[tabname]
		for col_num, value in enumerate(df.columns.values):
			worksheet.write(0, col_num, value, format3)
		worksheet.set_column('A:S', 14)
		worksheet.set_column('R:Y', 14.5, format2)
		worksheet.set_column('Z:AZ', 12.5, format1)
		#worksheet.set_column('V:X', 12.5)


		writer.save()
sqlparams = 1 #[custid, fromdate, todate]
def Main():
	x = TagnetData(tagserver, tagdatabase, tagusername, tagpassword, sqlprocedure , sqlparams)
	x.StoredProcedure2Csv()

	y = XlsxWriter(csvfile, excelfile)
	y.Excel()

	z = Email(smtp, port, fromaddr , recipients , subject , body , attachmentname)
	z.Email_data()

Main()