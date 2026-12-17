#Imports
import datetime
from datetime import date, timedelta, datetime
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
custid = ('22091',
'22190',
'30005',
'30013',
'30022',
'30023',
'30025',
'30046',
'30049',
'30050',
'30051',
'30052',
'30053',
'30054',
'30055',
'30056',
'30086',
'33091')
#fromdate = date.today() - timedelta(30)
#todate =  date.today()
sqlparams = custid #[custid, fromdate, todate]

sqlname1 = "DeliveriesPastWeek"
sql1 = '''


SELECT
isnull(masp.MasterPartnerName, par.PartnerName) as [Customer],
orders.PartnerPrimaryOrderID [ProNumber],
poh.Reference1,
poh.Reference2,
orders.ServiceLevel,
pfi.QuantityOnboarded,
orders.OrderStatus,
orde.ServiceProviderID [FC],
LD.City AS [LoadCity],
LD.State [LoadState],
LD.Zipcode [LoadZip],
UL.City AS [DeliveryCity],
UL.State AS [DeliveryState],
UL.Zipcode [DeliveryZip],

scheduled.evdate [ScheduledDate],
CAST(Orders.DLActualArrive as date) [POD Date],
substring(mi.note,1,(len(mi.note)-3)) as miles

FROM dbo.tagnet_appointmentSPN_Orders Orders

INNER JOIN  dbo.tagnet_AppointmentSPN_Partners Par
ON Par.PartnerID = Orders.PartnerID

INNER JOIN  dbo.tagnet_AppointmentSPN_PartnerOrderHeaders Poh
ON Poh.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID

left join dbo.tagnet_AppointmentSPN_partnerid2masterpartner as masp
on masp.PartnerID = orders.PartnerID

LEFT JOIN (SELECT partnerprimaryorderid,AddressType, Name, City, State, Zipcode
FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints
WHERE Addresstype = 'LD') as LD
ON Orders.PartnerPrimaryOrderID = LD.PartnerPrimaryOrderID
LEFT JOIN (SELECT partnerprimaryorderid,AddressType, Name, City, State, Zipcode
FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints
WHERE Addresstype = 'UL') as UL
ON Orders.PartnerPrimaryOrderID = UL.PartnerPrimaryOrderID

LEFT JOIN (SELECT JobRecId, NewOrderStateId, Min(AuditDate) AD 
FROM tagnet.audit.SPNOrders
GROUP BY JobRecId, NewOrderStateId) sysad
ON sysad.JobRecId = Orders.JobRecID AND sysad.NewOrderStateId = Orders.OrderState

outer apply (select top 1 serviceproviderID
from dbo.tagnet_AppointmentSPN_Orders as fc
where fc.partnerprimaryorderID = orders.PartnerPrimaryOrderID
and jobtype = 'Delivery'
AND fc.ServiceProviderID NOT IN (
    SELECT ServiceProviderID FROM tagnet_AppointmentSPN_ServiceProviders
    WHERE ISNULL(MasterSPCode, '' ) <> ''
) ) orde

OUTER APPLY (SELECT TOP 1 pon.partnerprimaryorderid, pon.note
FROM tagnet_AppointmentSPN_PartnerOrderNotes pon
WHERE notecode = 'Distance'
AND orders.PartnerPrimaryOrderID = pon.PartnerPrimaryOrderID
) mi

LEFT JOIN (SELECT
partnerprimaryorderid,
SUM(QuantityOnboarded) QuantityOnboarded,
SUM(Weight) Weight,
SUM(Qbft) Qbft
FROM tagnet_AppointmentSPN_PartnerFreightItems
GROUP BY partnerprimaryorderid
) pfi on
pfi.PartnerPrimaryOrderID = poh.PartnerPrimaryOrderID

outer apply(SELECT ord.PartnerPrimaryOrderID, max(DR.EventDate) evdate
FROM dbo.tagnet_AppointmentDispatchSPN_DailyResources dr, 
dbo.tagnet_AppointmentDispatchSPN_Job2Resource jr,
dbo.tagnet_appointmentSPN_Orders ord
WHERE dr.ResourceID = jr.ResourceID
AND ord.JobRecID =jr.JobRecID
and orders.PartnerPrimaryOrderID = ord.partnerprimaryorderID
group by ord.partnerprimaryorderid) Scheduled



WHERE --OrderState IN(5) -- Delivered and Approved
 orders.JobType in ('Delivery', 'Return')
AND Par.COPSBillingCustomer IN (
'22091',
'22190',
'30005',
'30013',
'30022',
'30023',
'30025',
'30046',
'30049',
'30050',
'30051',
'30052',
'30053',
'30054',
'30055',
'30056',
'30086',
'33091')

--and cast(isnull(sysad.ad,orders.DLActualArrive) as date) >= cast(getdate()-7 as date)
and cast(sysad.ad as date) >= DATEADD(dd, ((DATEDIFF(dd, '17530101', GETDATE()) / 7) * 7) - 7, '17530101')  -- Last Week's Monday
and  cast(sysad.ad as date) <= DATEADD(dd, ((DATEDIFF(dd, '17530101', GETDATE()) / 7) * 7) - 1, '17530101')
AND Orderstatus IN('Delivered and Approved', 'Confirmed Returned', 'Confirmed Destroyed','Orginal Return','LINEHAUL_RETURN')
and orders.DLActualArrive is not null
--and sysad.AD >= getdate()-7
GROUP BY
Par.PartnerName,
orders.PartnerPrimaryOrderID,
poh.Reference1,
poh.Reference2,
orders.ServiceLevel,
LD.City,
ld.state,
ld.zipcode,
ul.zipcode,
UL.City,
UL.State,
orders.orderstatus,
orde.ServiceProviderID,
Orders.DLActualArrive,
mi.note,
pfi.QuantityOnboarded,
scheduled.evdate,
 masp.MasterPartnerName







'''


sqlname2 = "Scheduled"

sql2 = '''

SELECT

c.PartnerPrimaryOrderID,
a.EventDate AS [Scheduled Date],
isnull(masp.MasterPartnerName, partner.PartnerName) as [Customer],
ul.city [DeliveryCity],
ul.state [DeliveryState],
ul.zipcode [DeliveryZip],
poh.Reference1,
poh.Reference2,
orde.ServiceProviderID as [FC]

/*(SELECT Zone
FROM dbo.tagnet_Geo_Zipcode2Zone AS GeoZ
WHERE GeoZ.Destination_Zipcode = c.DLZipcode
AND GeoZ.Origin_Zipcode = c.PUZipcode
AND GeoZ.PartnerID = '2') [Zone]*/

FROM tagnet.[dbo].[tagnet_AppointmentDispatchSPN_DailyResources] a
INNER JOIN [dbo].[tagnet_AppointmentDispatchSPN_Job2Resource] b
  ON a.[ResourceID] = b.[ResourceID]
INNER JOIN [dbo].[tagnet_AppointmentSPN_Orders] c
  ON b.JobRecID = c.JobRecID

outer apply (select top 1 serviceproviderID
from dbo.tagnet_AppointmentSPN_Orders as fc
where fc.partnerprimaryorderID = c.PartnerPrimaryOrderID
and jobtype = 'Delivery'
AND fc.ServiceProviderID NOT IN (
    SELECT ServiceProviderID FROM tagnet_AppointmentSPN_ServiceProviders
    WHERE ISNULL(MasterSPCode, '' ) <> ''
) ) orde

left join dbo.tagnet_AppointmentSPN_partnerid2masterpartner as masp
on masp.PartnerID = c.PartnerID

left join dbo.tagnet_AppointmentSPN_Partners as partner
on partner.PartnerID = c.PartnerID

INNER JOIN  dbo.tagnet_AppointmentSPN_PartnerOrderHeaders Poh
ON Poh.PartnerPrimaryOrderID = c.PartnerPrimaryOrderID

LEFT JOIN (SELECT partnerprimaryorderid,AddressType, Name, City, State, Zipcode
FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints
WHERE Addresstype = 'UL') as UL
ON c.PartnerPrimaryOrderID = UL.PartnerPrimaryOrderID


WHERE cast(a.[EventDate] as date) >= cast(GETDATE() as date)
 AND c.JobType in ('DELIVERY', 'Pickup')
--AND c.partnerID = '2'
--AND A.EVENTDATE > GETDATE()-365
--AND c.OrderState NOT IN (10,50,82)
AND c.PartnerID NOT IN (3,999,99,9263)
--and c.DLActualArrive is null
AND partner.COPSBillingCustomer IN (
'22091',
'22190',
'30005',
'30013',
'30022',
'30023',
'30025',
'30046',
'30049',
'30050',
'30051',
'30052',
'30053',
'30054',
'30055',
'30056',
'30086',
'33091')


GROUP BY 
c.JobControlNumber,
a.EventDate,
c.partnerID,
orde.ServiceProviderID,
c.PartnerPrimaryOrderID,
c.DLActualArrive,
 masp.MasterPartnerName
 ,partner.PartnerName,
poh.Reference1,
poh.Reference2,
c.DLZipcode,
c.PUZipcode,
ul.city,
ul.state,
ul.zipcode,
c.jobrecID


'''



# Files
csvfile1 = 'E:\\Python code\\files\\'+sqlname1+'.csv'
excelfile = 'E:\\Python code\\files\\'+sqlname1+'.xlsx'
csvfile2 = 'E:\\Python code\\files\\'+sqlname2+'.csv'
#csvfile2 = 'E:\\Python code\\files\\'+sqlname2+'.csv'
#Date Variables

today = datetime.today()
yesterday = today - timedelta(days=1)
eightdaysago = yesterday - timedelta(days=6)

# Email Info
smtp = 'smtp-relay.example.com'
port = 587
username = 'masked_user'
fromaddr = username
password = '********'
recipients = ['user_17a4fe@example.com','user_d1d357@example.com', 'user_17a4fe@example.com', 'user_dc3ab7@example.com','user_36dd03@example.com']
#recipients = ['user_17a4fe@example.com']
subject = "Dania Deliveries And Scheduled " + today.strftime('%m/%d/%y')
tabname = "Deliveries Past Week"
body = "Hello,\n\n Attached is the Delivery Report.\n\n Thank you!"
attachmentname = subject+'.xlsx'

class TagnetData:
	def __init__(self, server, database, username, password, sql, csvfile):
		self.server = server
		self.database = database
		self.username = username
		self.password = password
		#self.sqlprocedure = sqlprocedure
		#self.params = params
		#self.sql = sql
		#self.csvfile = csvfile

	'''def StoredProcedure2Csv(self):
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

		return csvfile'''


	def Sql2Csv(self, sql, csvfile):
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
	def __init__(self, smtp, port, username, password, fromaddr , recipients , subject , body , attachmentname):
		self.smtp = smtp
		self.port = port
		self.username = username
		self.password = password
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
	   # server.starttls()
	    server.login(fromaddr, password)
	    text = msg.as_string()
	    server.sendmail(fromaddr, recipients, text)
	    server.quit()

class XlsxWriter:
	def __init__(self, csvfile1,csvfile2, excelfile):
		self.csvfile1 = csvfile1
		self.csvfile2 = csvfile2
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


		






		df = pd.read_csv(csvfile1, encoding='utf-8')
		df.to_excel(writer, sheet_name=tabname, index=False, header=False, startrow=1)

		#Excel Formatting
		worksheet = writer.sheets[tabname]
		for col_num, value in enumerate(df.columns.values):
			worksheet.write(0, col_num, value, format3)
		worksheet.set_column('A:S', 14)
		worksheet.set_column('U:AA', 12.5, format4)
		#worksheet.set_column('V:X', 12.5)

		df2 = pd.read_csv(csvfile2, encoding='utf-8')
		#for i, x in enumerate(df2['InvoiceDate']):
			#x = datetime.strptime(x, '%m/%d/%Y')
		#df2['InvoiceDate'] = pd.to_datetime(df2['InvoiceDate'])
		#df2 = df2[(df2['InvoiceDate'] >= eightdaysago) & (df2['InvoiceDate'] <= yesterday)] 
		#df2 = df2.strptime(['InvoiceDate'], '%m/%d/%Y')
		#df2['InvoiceDate'] = pd.to_datetime(df2['InvoiceDate']).dt.date
		#df2=df2.drop(df2[df2.['InvoiceDate']<'2022-04-25'])
		df2.to_excel(writer, sheet_name="Scheduled", index=False, header=False, startrow=1)
		#df2[(df2['InvoiceDate'] > '2022-01-01') & (df2['InvoiceDate'] < '2022-01-07')]
		
			#Excel Formatting
		worksheet2 = writer.sheets["Scheduled"]
		for col_num, value in enumerate(df2.columns.values):
			worksheet2.write(0, col_num, value, format3)
		worksheet2.set_column('A:S', 14)
		worksheet2.set_column('U:AA', 12.5, format4)
		#worksheet.set_column('V:X', 12.5)
		#df2[(df2['InvoiceDate'] > '2022-01-01') & (df2['InvoiceDate'] < '2022-01-07')]


		
		


		writer.save()

def Main():
	w = TagnetData(tagserver, tagdatabase, tagusername, tagpassword, sql1, csvfile1)
	w.Sql2Csv(sql1, csvfile1)
	x = TagnetData(tagserver, tagdatabase, tagusername, tagpassword, sql2, csvfile2)
	x.Sql2Csv(sql2, csvfile2)

	y = XlsxWriter(csvfile1,csvfile2, excelfile)
	y.Excel()

	z = Email(smtp, port, username, password, fromaddr , recipients , subject , body , attachmentname)
	z.Email_data()

Main()