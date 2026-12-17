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

# SQL Variables
custid = ('30145')
#fromdate = date.today() - timedelta(30)
#todate =  date.today()
sqlprocedure = "tagnet_Parker_SPNCustomerInvoiceDetails4"
sqlparams  =custid #[custid, fromdate, todate]
sql = '''

SELECT
--c.jobrecid,
c.JobControlNumber,
c.PartnerPrimaryOrderID,
CASE WHEN sp.MasterSPCode is NULL OR sp.MasterSPCode ='' THEN c.ServiceProviderID ELSE sp.MasterSPCode END [MasterFC],
c.ServiceProviderID [FC],
--CASE WHEN act.ServiceProviderID IS NOT NULL THEN 1 ELSE 0 END Active,
--CASE WHEN alt.ServiceProviderID IS NOT NULL THEN 1 ELSE 0 END Alt,
a.DriverUsername,
a.Route,
zone.Zone,
c.PUZipcode,
c.DLZipcode,
a.EventDate,
c.DLActualArrive [POD],
c.ServiceLevel,
c.JobType,
c.OrderStatus,
(CASE WHEN (d.eDEMANDResponse IS NULL AND e.JobRecID IS NULL)  THEN 0  else 1 end) as 'eDemand',
(CASE WHEN f.JobRecID IS NULL  THEN 0  else 1 end) as 'OutForDeliveryScan',
(CASE WHEN g.JobRecID IS NULL  THEN 0  else 1 end) as 'DeliveryScan',
Items,
Wgt,
Cbft

FROM [dbo].tagnet_AppointmentDispatchSPN_DailyResources a

INNER JOIN [dbo].tagnet_AppointmentDispatchSPN_Job2Resource b
ON a.ResourceID = b.ResourceID

INNER JOIN [dbo].tagnet_AppointmentSPN_Orders c
ON b.JobRecID = c.JobRecID

LEFT JOIN [dbo].tagnet_AppointmentSPN_ServiceProviders sp
ON c.ServiceProviderID = sp.ServiceProviderID

LEFT JOIN (SELECT PartnerPrimaryOrderID, SUM(QuantityOnboarded) Items, SUM(Weight) Wgt, SUM(qbft) Cbft
FROM [dbo].tagnet_AppointmentSPN_PartnerFreightItems
GROUP BY PartnerPrimaryOrderID
) pfi
ON pfi.PartnerPrimaryOrderID = c.PartnerPrimaryOrderID

LEFT OUTER JOIN [dbo].tagnet_AppointmentSPN_eDEMANDResponses d
ON b.JobRecID = d.JobRecID

OUTER APPLY( SELECT top 1 *
FROM [dbo].tagnet_AppointmentSPN_eDEMANDSurveys x
WHERE x.JobRecID = b.JobRecID
) e

OUTER APPLY (SELECT top 1 ome.JobRecID
FROM [dbo].tagnet_AppointmentSPN_OrderMovementEvents ome
WHERE ome.JobRecID = c.JobRecID
AND ome.MovementCode = 'OutForDelivery'
--AND c.ServiceProviderID = ome.MovementFacilityId
) f

OUTER APPLY (SELECT top 1 ome2.JobRecID
FROM [dbo].tagnet_AppointmentSPN_OrderMovementEvents ome2
WHERE ome2.JobRecID = c.JobRecID
AND ome2.MovementCode = 'DELIVERED'
--AND c.ServiceProviderID = ome2.MovementFacilityId
) g


OUTER APPLY (SELECT TOP 1 Geo.Zone
FROM [dbo].tagnet_Geo_Zipcode2Zone Geo
WHERE  Geo.Destination_Zipcode = c.DLZipcode
AND Geo.Origin_Zipcode = c.PUZipcode
AND Geo.PartnerID = 2
) zone

/*
OUTER APPLY (
select top 1 zr.ServiceProviderID
from dbo.tagnet_Geo_Zipcode2RouteSPN zr
where zr.IsActiveForNewWork = 1
AND (sp.MasterSPCode = zr.ServiceProviderID
OR c.ServiceProviderID = zr.ServiceProviderID)
AND zr.ServiceProviderID IS NOT NULL) act

OUTER APPLY (
SELECT  top 1 alt.ServiceProviderID
FROM [tagnet].[dbo].[tagnet_AppointmentSPN_AlternativeServiceProviderByZipcode] alt
WHERE (sp.MasterSPCode = alt.ServiceProviderID
OR c.ServiceProviderID = alt.ServiceProviderID)
AND alt.ServiceProviderID IS NOT NULL
) alt
*/

WHERE --a.EventDate >= CAST(GETDATE()-1 as date)
--AND a.EventDate < CAST(GETDATE() as date)
--AND
c.OrderState != 10
AND c.JobType in ('DELIVERY')  
and EventDate >= getdate()-1
--AND c.ServiceLevel != 'Will Call'
--AND b.JobRecID = 'E01ED93A-AD8A-4877-B483-BE6E1237FF1F'
'''

# Files
csvfile = 'E:\\Python code\\files\\'+sqlprocedure+'.csv'
excelfile = 'E:\\Python code\\files\\'+sqlprocedure+'.xlsx'
#Date Variables 
today = date.today()
yesterday = today - timedelta(days=1)
#eightdaysago = yesterday - timedelta(days=6)

# Email Info
smtp = 'smtp-relay.example.com'
port = 25
fromaddr = 'user_6d686e@example.com'
recipients = ['user_17a4fe@example.com']
subject = "EDemand  " + yesterday.strftime('%m/%d/%y')
tabname = "Data"
body = "Hello,\n\n Attached are the deliveries for the previous day.\n\n Thank you!"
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

		df = pd.read_csv(csvfile, encoding='utf-8')
		df.to_excel(writer, sheet_name=tabname, index=False, header=False, startrow=1)

		#Excel Formatting
		worksheet = writer.sheets[tabname]
		for col_num, value in enumerate(df.columns.values):
			worksheet.write(0, col_num, value, format3)
		worksheet.set_column('A:S', 14)
		worksheet.set_column('U:AA', 12.5, format5)
		#worksheet.set_column('V:X', 12.5)


		writer.save()

def Main():
	x = TagnetData(tagserver, tagdatabase, tagusername, tagpassword, sqlprocedure , sqlparams)
	x.StoredProcedure2Csv()

	y = XlsxWriter(csvfile, excelfile)
	y.Excel()

	z = Email(smtp, port, fromaddr , recipients , subject , body , attachmentname)
	z.Email_data()

Main()