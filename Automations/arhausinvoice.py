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
custid = '30190'
#custid = '30145'
#fromdate = date.today() - timedelta(30)
#todate =  date.today()
sqlprocedure = "tagnet_Parker_SPNCustomerInvoiceDetails4"
sqlparams = custid #[custid, fromdate, todate]
sql = '''
DECLARE @CustID int

SET @CustID = '30190'

SELECT
par.PartnerName,
cops.HIInvoiceNo InvoiceNo,
j2c.COPSControlNumber ControlNumber,
ord.PartnerPrimaryOrderID,
poh.Reference1,
poh.Reference2,
CAST(poh.DateAdded as date) DateAdded,
CAST(onb.minob as date) [Onboard/FirstScan],
CAST(dl.maxdl as date) POD,
CAST(Cops.HIInvoiceDate as date) InvoiceDate,
ld.city [OR City],
ld.state [OR State],
ld.zipcode [OR Zip],
lastdl.dlName,
ul.city [DL City],
ul.state [DL State],
ul.zipcode [DL Zip],
GeoZ.Zone,
GeoZ.Distance,

--(select ld.zipcodeas as zip1 , ul.zipcode as zip2, ST_DISTANCE(zip1.geog, zip2.geog) distance
--from 'fh-bigquery.gis.zipcodes' zip1, 'fh-bigquery.gis.zipcodes' zip2 where zip1 != zip2) [mileage]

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

Cops.Total as [Total],
SUM(ISNULL(RevenueAddOns,0)) AddOnTotal,
SUM(ISNULL(RevenueBaseRate,0)) Base,
SUM(ISNULL(RevenueBeyond,0)) Beyond,
SUM(ISNULL(RevenueTechnology,0)) Other,
SUM(ISNULL(RevenueFSC,0)) As FSC,
SUM(ISNULL(oa.Transportation,0)) Transportation,
SUM(ISNULL(RevenueAddOns,0)) - SUM(ISNULL(oa.Transportation,0)) Accessorials,
--SUM(ISNULL(RevenueAddOns,0) - Transportation) Accessorials,

STUFF((SELECT REPLICATE(STUFF(sk.Sku, 1, 0, ', '), sk.Quantity)
FROM dbo.tagnet_AppointmentSPN_PartnerFreightItems sk
WHERE sk.PartnerPrimaryOrderID = ord.partnerprimaryorderid
FOR xml PATH ('')), 1, 1, '') Skus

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
AND CustomerNumber = @CustID
--AND datepart(w,HIInvoiceDate) = datepart(w,dateadd(w, -7, getdate()))
--AND datepart(yyyy,HIInvoiceDate) = datepart(yyyy,DATEADD(w, -7, getdate()))

and HIInvoiceDate >= DATEADD(dd,  0, DATEADD(ww, DATEDIFF(ww, 0, DATEADD(dd, -1, getdate())) - 1, 0))
and HIInvoiceDate < DATEADD(dd,  6, DATEADD(ww, DATEDIFF(ww, 0, DATEADD(dd, -1, getdate())) - 1, 0))

) cops on cops.ControlNumber = j2c.COPSControlNumber

LEFT JOIN (SELECT partnerprimaryorderid,
AddressType,
Name,
City,
State,
Zipcode
FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints
WHERE Addresstype = 'LD'
) LD on ord.PartnerPrimaryOrderID = LD.PartnerPrimaryOrderID

LEFT JOIN (SELECT partnerprimaryorderid,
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

--WHERE ord.PartnerPrimaryOrderID = '213U39329'
--Where ord.PartnerPrimaryOrderID IN ('213U39059', '213U39329')
--where ControlNumber = '41558047'

OUTER APPLY (SELECT TOP 1 a.PartnerPrimaryOrderID, a.ServiceLevel, DLName, a.OrderStatus, a.totalweight, DLZipcode, PUZipcode, PartnerID
FROM dbo.tagnet_appointmentSPN_Orders a
WHERE a.Jobtype = 'delivery'
AND ord.PartnerPrimaryOrderID = a.PartnerPrimaryOrderID
and OrderState not in(10,50,62,82)
ORDER BY a.DLActualArrive DESC) LastDL


outer apply (select top 1 Zone, distance, PartnerID
FROM dbo.tagnet_Geo_Zipcode2Zone as GeoZ
where GeoZ.PartnerID = ord.PartnerID
and GeoZ.Destination_Zipcode = lastDL.DLZipcode
and GeoZ.Origin_Zipcode = lastDL.PUZipcode
) as GeoZ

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
ld.state,
ld.zipcode,
ul.city,
ul.state,
ul.zipcode,
pfi.QuantityOnboarded,
pfi.Weight,
pfi.Qbft,
Cops.HIInvoiceDate,
Cops.Total,
GeoZ.Zone,
GeoZ.Distance,
par.PartnerName,
lastdl.DLName

ORDER BY cops.HIInvoiceNo


--END




'''

# Files
csvfile = 'E:\\Python code\\files\\'+sqlprocedure+'.csv'
excelfile = 'E:\\Python code\\files\\'+sqlprocedure+'.xlsx'
#Date Variables 
today = date.today()
yesterday = today - timedelta(days=2)
eightdaysago = yesterday - timedelta(days=6)

# Email Info
smtp = 'smtp-relay.example.com'
port = 25
fromaddr = 'user_b3a797@example.com'
recipients = ['user_17a4fe@example.com','user_da1fa5@example.com','user_18ac48@example.com', 'user_edee65@example.com','user_c0f239@example.com', 'user_f374a7@example.com', 'user_db5228@example.com','user_6d7ddd@example.com']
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

		#xadd = ['Invoiced To: Arhaus, LLC c/o Concur Invoice Capture, 10700 Prairie Lakes Dr, Eden Prairie, MN 55344']
		#yname = ['Invoiced From: Progistics Distribution Inc /FragilePak']
		#zadd = ['PO Box 5045, Hayward CA 94540']
		#anumb = ['Phone#: 888-277-6637 x236']
		#btax = ['TaxID: 45-5485791']

		
		df70 = df[['InvoiceDate', 'InvoiceNo', 'Total']]
		#df70['Total'] = df70['Total'].replace({True: 1, False: 0})
		#df70['Total'] = df70['Total']

		column_name = "Total"
		column_sum = df[column_name].sum()

		#xadd = sum('Total')



		pivotsummary = pd.pivot_table(df70,
			index='InvoiceNo',
			values = ['Total'],
			aggfunc= {'Total': np.sum},
			margins= True,
			dropna=False,
			margins_name= 'Sum'
			)
		pivotsummary.to_excel(writer, sheet_name="Summary", index=False, header=False, startrow=14, startcol=1)
		worksheet1 = writer.sheets["Summary"]
		for col_num, value in enumerate(pivotsummary.columns.values):
			worksheet1.write(13, col_num + 1, value, format4)
		for row_num, value in enumerate(pivotsummary.index):
			worksheet1.write(row_num + 14,0, value, format4)
		
		worksheet1.insert_image('A1', 'Capturelogo.png')

		
		worksheet1.write(3,0, 'Invoice Date:')
		worksheet1.write(3,1, eightdaysago.strftime('%m/%d/%y')+ " to "+ yesterday.strftime('%m/%d/%y'))
		worksheet1.write(4,0,'Invoiced To:')
		worksheet1.write(4,1,'Arhaus, LLC c/o Concur Invoice Capture')
		worksheet1.write(5,1,'10700 Prairie Lakes Dr.')
		worksheet1.write(6,1,'Eden Prairie, MN 55344')
		worksheet1.write(7,0,'Invoiced From:')
		worksheet1.write(7,1,'Progistics Distribution Inc /FragilePak')
		worksheet1.write(8,1,'PO Box 5045')
		worksheet1.write(9,1,'Hayward, CA 94540')
		worksheet1.write(10,0, "Phone#:")
		worksheet1.write(10,1, "888-277-6637 x236")
		worksheet1.write(11,0, "TaxID:")
		worksheet1.write(11,1, "45-5485791")
		worksheet1.write(12,0, "Total:")
		worksheet1.write(12,1,  column_sum)



		worksheet1.write(13,0, "Invoice")


		worksheet1.set_column('A:A', 14, format1)
		worksheet1.set_column('B:B', 33, format1)
		
		df.to_excel(writer, sheet_name=tabname, index=False, header=False, startrow=1)

		

		#Excel Formatting
		worksheet = writer.sheets[tabname]
		for col_num, value in enumerate(df.columns.values):
			worksheet.write(0, col_num, value, format3)
		worksheet.set_column('A:A', 14)
		worksheet.set_column('B:S', 14)
		worksheet.set_column('U:X', 12.5)
		worksheet.set_column('Y:AF', 12.5, format5)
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