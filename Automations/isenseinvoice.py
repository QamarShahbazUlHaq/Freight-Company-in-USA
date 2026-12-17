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
custid = '30278'
#fromdate = date.today() - timedelta(30)
#todate =  date.today()
sqlprocedure = "tagnet_Parker_SPNCustomerInvoiceDetails4"
sqlparams = custid #[custid, fromdate, todate]
sql = '''

SELECT
cops.HIInvoiceNo InvoiceNo,
j2c.COPSControlNumber ControlNumber,
ord.PartnerPrimaryOrderID,
poh.Reference1,
poh.Reference2,
CAST(poh.DateAdded as date) DateAdded,
cast(pu.[Pickup Date] as date) Pickup,
CAST(onb.minob as date) [Onboard/FirstScan],
CAST(dl.maxdl as date) POD,
CAST(Cops.HIInvoiceDate as date) InvoiceDate,
poh.ShipperName,
ld.Address1,
ld.Address2,
ld.city [OR City],
ld.state [OR State],
ld.zipcode [OR Zip],
ul.Name,
ul.Address1,
ul.Address2,
ul.city [DL City],
ul.state [DL State],
ul.zipcode [DL Zip],

ISNULL(
STUFF((SELECT ', '+ ord2.ServiceLevel
FROM dbo.tagnet_AppointmentSPN_orders ord2
WHERE ord2.partnerprimaryorderid = ord.partnerprimaryorderid
AND jobtype = 'delivery'
AND OrderState NOT IN(10,50,82)
GROUP BY ord2.partnerprimaryorderid, ord2.ServiceLevel
FOR xml PATH ('')), 1, 1, ''),

STUFF((SELECT ', '+ ord2.ServiceLevel
FROM dbo.tagnet_AppointmentSPN_orders ord2
WHERE ord2.partnerprimaryorderid = ord.partnerprimaryorderid
AND jobtype = 'pickup'
AND OrderState NOT IN(10,50,82)
GROUP BY ord2.partnerprimaryorderid, ord2.ServiceLevel
FOR xml PATH ('')), 1, 1, '')
) ServiceLevel,

ISNULL(
STUFF((SELECT ', '+ ord2.ServiceProviderID
FROM dbo.tagnet_AppointmentSPN_orders ord2
WHERE ord2.partnerprimaryorderid = ord.partnerprimaryorderid
AND jobtype = 'delivery'
AND OrderState NOT IN(10,50,82)
GROUP BY ord2.partnerprimaryorderid, ord2.ServiceProviderID
FOR xml PATH ('')), 1, 1, ''),

STUFF((SELECT ', '+ ord2.ServiceProviderID
FROM dbo.tagnet_AppointmentSPN_orders ord2
WHERE ord2.partnerprimaryorderid = ord.partnerprimaryorderid
AND jobtype = 'pickup'
AND OrderState NOT IN(10,50,82)
GROUP BY ord2.partnerprimaryorderid, ord2.ServiceProviderID
FOR xml PATH ('')), 1, 1, '')
) ServiceProviderID,

pfi.QuantityOnboarded OnbPieces,
pfi.Weight Weight,
pfi.Qbft CubicFeet,

Cops.Total,
--SUM(ISNULL(RevenueAddOns,0)) AddOnTotal,
SUM(ISNULL(RevenueBaseRate,0)) Base,
SUM(ISNULL(RevenueBeyond,0)) Beyond,
SUM(ISNULL(RevenueTechnology,0)) Other,
SUM(ISNULL(RevenueFSC,0)) As FSC,
SUM(ISNULL(oa.Transportation,0)) Transportation,
SUM(ISNULL(RevenueAddOns,0)) - SUM(ISNULL(oa.Transportation,0)) Accessorials,

STUFF((SELECT ', '+CONCAT(a.AccessorialCode,' - ', SUM(a.AccessorialRevenueAmount))
FROM tagnet_AppointmentSPN_OrderAccessorials a
JOIN dbo.tagnet_AppointmentSPN_orders o ON o.JobRecID = a.JobRecID
WHERE o.partnerprimaryorderid = ord.partnerprimaryorderid
AND a.AccessorialCode <> 'Transportation'
AND a.AccessorialRevenueAmount > 0
GROUP BY a.jobrecid, a.AccessorialCode
FOR xml PATH ('')), 1, 1, '') AccessorialTypes,

(
quotes.Base +
quotes.Beyond +
quotes.FSC +
quotes.Transportation +
quotes.Accessorials) QuoteTotal,

quotes.Base QuoteBase,
quotes.Beyond QuoteBeyond,
quotes.FSC QuoteFSC,
quotes.Transportation QuoteTransportation,
quotes.Accessorials QuoteAccessorials

/*
STUFF((SELECT REPLICATE(STUFF(sk.Sku, 1, 0, ', '), sk.Quantity)
FROM dbo.tagnet_AppointmentSPN_PartnerFreightItems sk
WHERE sk.PartnerPrimaryOrderID = ord.partnerprimaryorderid
FOR xml PATH ('')), 1, 1, '') Skus*/

FROM tagnet_AppointmentSPN_Orders ord

LEFT JOIN dbo.tagnet_AppointmentSPN_Partners par on par.PartnerID = ord.partnerID

LEFT JOIN dbo.tagnet_AppointmentSPN_PartnerOrderHeaders poh on poh.PartnerPrimaryOrderID = ord.PartnerPrimaryOrderID

JOIN tagnet_AppointmentSPN_JobRecID2COPSControlNumber j2c on j2c.JobRecID = ord.JobRecID

LEFT JOIN (SELECT b.JobRecID,
SUM(a.AccessorialRevenueAmount) Transportation
FROM tagnet_AppointmentSPN_OrderAccessorials a
INNER JOIN tagnet_AppointmentSPN_Orders b on b.JobRecID = a.JobRecID
WHERE  a.AccessorialCode = 'Transportation'
GROUP BY b.JobRecID
) oa on oa.JobRecID = ord.jobrecid

JOIN (SELECT ControlNumber,
HIInvoiceDate,
HIInvoiceNo,
RateAmount01+RateAmount02+RateAmount03+RateAmount04+RateAmount05+RateAmount06+RateAmount07+RateAmount08+RateAmount09+RateAmount10+RateAmount11 Total
FROM dbo.tagnet_COPS_OrderFile
WHERE StatusCode = 'H'
AND (RateAmount01+RateAmount02+RateAmount03+RateAmount04+RateAmount05+RateAmount06+RateAmount07+RateAmount08+RateAmount09+RateAmount10+RateAmount11) != 0
AND CustomerNumber = 30278
AND HIInvoiceDate >= cast(getdate()-9 as date)
AND HIInvoiceDate < cast(getdate()-2 as date)


) cops on cops.ControlNumber = j2c.COPSControlNumber

LEFT JOIN (SELECT partnerprimaryorderid,
Address1,
Address2,
AddressType,
Name,
City,
State,
Zipcode
FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints
WHERE Addresstype = 'LD'
) LD on ord.PartnerPrimaryOrderID = LD.PartnerPrimaryOrderID

LEFT JOIN (SELECT partnerprimaryorderid,
Address1,
Address2,
AddressType,
Name,
City,
State,
Zipcode
FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints
WHERE Addresstype = 'UL'
) UL on ord.PartnerPrimaryOrderID = UL.PartnerPrimaryOrderID

LEFT JOIN (SELECT
partnerprimaryorderid,
SUM(QuantityOnboarded) QuantityOnboarded,
SUM(Weight) Weight,
SUM(Qbft) Qbft
FROM tagnet_AppointmentSPN_PartnerFreightItems
GROUP BY partnerprimaryorderid
) pfi on pfi.PartnerPrimaryOrderID = ord.PartnerPrimaryOrderID

LEFT JOIN (SELECT PartnerPrimaryOrderID, MAX(DLActualArrive) maxdl
FROM tagnet_AppointmentSPN_Orders
WHERE jobtype  = 'delivery'
AND OrderState NOT IN(10,50,82)
GROUP BY PartnerPrimaryOrderID
) dl on dl.partnerprimaryorderid = ord.partnerprimaryorderid

LEFT JOIN (SELECT PartnerPrimaryOrderID, MIN(MovementDate) minob
FROM tagnet_AppointmentSPN_OrderMovementEvents ome
JOIN tagnet_AppointmentSPN_Orders o ON o.JobRecID = ome.JobRecID
--WHERE MovementCode = 'SetOnboardScan'
GROUP BY PartnerPrimaryOrderID
) onb on onb.PartnerPrimaryOrderID = ord.PartnerPrimaryOrderID

LEFT JOIN(SELECT PartnerPrimaryOrderID, min(PUActualArrive) as [Pickup Date]
FROM dbo.tagnet_appointmentSPN_Orders
WHERE jobtype = 'vendor_pickup'
AND OrderState NOT IN (10,50,82)
group by PartnerPrimaryOrderID) pu
ON pu.PartnerPrimaryOrderID = ord.PartnerPrimaryOrderID

OUTER APPLY (SELECT TOP 1 oql.*
FROM [dbo].[tagnet_SPNQuoting_OrderQuoteLog] oql
WHERE oql.PartnerPrimaryOrderID = ord.PartnerPrimaryOrderID
) quotes

--where ord.PartnerID = 529

GROUP BY
cops.HIInvoiceNo,
j2c.COPSControlNumber,
ord.PartnerPrimaryOrderID,
dl.maxdl,
onb.minob,
poh.DateAdded,
poh.Reference1,
poh.Reference2,
ld.city,
pu.[Pickup Date],
ld.state,
ld.zipcode,
ul.city,
ul.state,
ul.zipcode,
ld.Address1,
ld.Address2,
Ul.Name,
Ul.Address1,
Ul.Address2,
poh.ShipperName,
pfi.QuantityOnboarded,
pfi.Weight,
pfi.Qbft,
Cops.HIInvoiceDate,
Cops.Total,
quotes.Base,
quotes.Beyond,
quotes.FSC,
quotes.Transportation,
quotes.Accessorials

ORDER BY cops.HIInvoiceNo


'''

# Files
csvfile = 'E:\\Python code\\files\\'+sqlprocedure+'.csv'
excelfile = 'E:\\Python code\\files\\'+sqlprocedure+'.xlsx'
#Date Variables 
today = date.today()
yesterday = today - timedelta(days=3)
eightdaysago = yesterday - timedelta(days=6)

# Email Info
smtp = 'smtp-relay.example.com'
port = 25
fromaddr = 'user_b3a797@example.com'
#recipients = ['user_17a4fe@example.com', 'user_646bd4@example.com', 'user_886ba4@example.com', 'user_17a4fe@example.com', 'user_821fd2@example.com']
recipients = ['user_91a839@example.com','user_0328c1@example.com','user_a4b51b@example.com','user_f8a36b@example.com']
subject = "7 Day Customer Invoice Detail " + eightdaysago.strftime('%m/%d/%y')+ " to "+ yesterday.strftime('%m/%d/%y')
tabname = "invoicedetail"
body = "Hello,\n\n Attached are the FragilePak Invoicing details for the past 7 days.\n\n Thank you!"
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
		worksheet.set_column('U:W', 12.5, format1)
		worksheet.set_column('X:CA', 12.5, format5)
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