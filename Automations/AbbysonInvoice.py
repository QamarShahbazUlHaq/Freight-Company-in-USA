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
custid = ('30006',
'30143',
'30182',
'30183')

#fromdate = date.today() - timedelta(30)
#todate =  date.today()
sqlprocedure = "tagnet_Parker_SPNCustomerInvoiceDetails4"
sqlparams = custid #[custid, fromdate, todate]
sql = '''





SELECT
--cops.ControlNumber,
poh.PartnerPrimaryOrderID [ProNumber/Tracking],
ISNULL(poh.Reference1,cops.Reference) Reference1,
CONVERT(varchar, DateAdded, 101) DateAdded,

isnull(CAST(onb.minob as date),

(Select cast(max(ome2.movementdate) as date)
from dbo.tagnet_AppointmentSPN_OrderMovementEvents_Archive ome2,
dbo.tagnet_AppointmentSPN_orders ord2
where ord2.partnerprimaryorderID = poh.PartnerPrimaryOrderID
and ome2.JobRecID = ord2.JobRecID

group by ord2.PartnerPrimaryOrderID


)


) [Onboard/FirstScan],
MIN(contact1.notedate) [FirstContact],
MAX(re.notedate) [RE Date],

(SELECT MAX(DR.EventDate)
FROM dbo.tagnet_AppointmentDispatchSPN_DailyResources dr, 
dbo.tagnet_AppointmentDispatchSPN_Job2Resource jr,
dbo.tagnet_AppointmentSPN_orders orders
WHERE dr.ResourceID = jr.ResourceID
and orders.PartnerPrimaryOrderID = poh.PartnerPrimaryOrderID
AND orders.JobRecID =jr.JobRecID
group by orders.PartnerPrimaryOrderID) [Scheduled For],

ISNULL(CONVERT(varchar, MAX(dl.maxdl), 101), CONVERT(varchar, cops.DLActualDate, 101)) POD,
CONVERT(varchar, cops.HIInvoiceDate, 101) [InvoiceDate],
--ISNULL(poh.ServiceLevel, cops.ServiceType) ServiceLevel,

--cops2.Rate10 [Rate10(FSC)],
cops2.TotalCharges TotalCharges


--ard.CurrentBalance [Balance],
--CASE WHEN CAST(cops.HIInvoiceDate as date) >= CAST((GETDATE()-30) as date) THEN ard.CurrentBalance ELSE 0 END [Current]






FROM dbo.tagnet_COPS_OrderFile cops



LEFT JOIN dbo.tagnet_AppointmentSPN_JobRecID2COPSControlNumber jrc
ON cops.ControlNumber = jrc.COPSControlNumber AND cops.CompanyNumber = jrc.COPSCompanyNumber

LEFT JOIN tagnet_AppointmentSPN_orders ord
ON jrc.JobRecID = ord.JobRecID

LEFT JOIN (SELECT PartnerPrimaryOrderID, NoteCode, NoteDate
FROM dbo.tagnet_AppointmentSPN_OrderNotes onot
WHERE onot.Notecode = 'RE') re
ON re.PartnerPrimaryOrderID = ord.PartnerPrimaryOrderID

LEFT JOIN (SELECT b.JobRecID,
SUM(a.AccessorialRevenueAmount) Transportation
FROM tagnet_AppointmentSPN_OrderAccessorials a
INNER JOIN tagnet_AppointmentSPN_Orders b on b.JobRecID = a.JobRecID
WHERE  a.AccessorialCode = 'Transportation'
GROUP BY b.JobRecID
) oa on oa.JobRecID = ord.jobrecid

LEFT JOIN tagnet_AppointmentSPN_PartnerOrderHeaders poh
ON ord.PartnerPrimaryOrderID = poh.PartnerPrimaryOrderID

INNER JOIN dbo.tagnet_COPS_ARSummaryData ard
ON ard.ControlOrInvoiceNumber = cops.ControlNumber

LEFT JOIN (SELECT ControlNumber, HIInvoiceNo, HIInvoiceDate,
SUM(RateAmount10) rate10,
SUM(RateAmount01+RateAmount02+RateAmount03+RateAmount04+
RateAmount05+RateAmount06+RateAmount07+RateAmount08+RateAmount09
+RateAmount10+RateAmount11) TotalCharges
FROM dbo.tagnet_COPS_OrderFile
WHERE StatusCode = 'H'
GROUP BY
ControlNumber,
HIInvoiceNo,
HIInvoiceDate) cops2 ON
cops2.ControlNumber = cops.ControlNumber

LEFT JOIN dbo.tagnet_AppointmentSPN_Partners par on
par.PartnerID = poh.partnerID


LEFT JOIN (SELECT PartnerPrimaryOrderID, MAX(DLActualArrive) maxdl
FROM tagnet_AppointmentSPN_Orders
WHERE jobtype = 'delivery'
GROUP BY PartnerPrimaryOrderID) dl ON
dl.partnerprimaryorderid = poh.partnerprimaryorderid

LEFT JOIN (SELECT PartnerPrimaryOrderID, MIN(MovementDate) minob
FROM tagnet_AppointmentSPN_OrderMovementEvents ome
JOIN tagnet_AppointmentSPN_Orders o ON o.JobRecID = ome.JobRecID
--WHERE MovementCode = 'SetOnboardScan'
GROUP BY PartnerPrimaryOrderID
) onb on onb.PartnerPrimaryOrderID = ord.PartnerPrimaryOrderID

LEFT JOIN (SELECT partnerprimaryorderid,
AddressType,
Name,
City,
State,
Zipcode
FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints
WHERE Addresstype = 'UL'
) UL on ord.PartnerPrimaryOrderID = UL.PartnerPrimaryOrderID

LEFT JOIN (SELECT partnerprimaryorderid,
AddressType,
Name,
City,
State,
Zipcode
FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints
WHERE Addresstype = 'LD'
) LD on ord.PartnerPrimaryOrderID = LD.PartnerPrimaryOrderID

OUTER APPLY (SELECT TOP 1 a.PartnerPrimaryOrderID, a.ServiceLevel, DLName, a.OrderStatus, a.totalweight, DLZipcode, PUZipcode, PartnerID
FROM dbo.tagnet_appointmentSPN_Orders a
WHERE a.Jobtype = 'delivery'
AND ord.PartnerPrimaryOrderID = a.PartnerPrimaryOrderID
and OrderState not in(10,50,62,82)
ORDER BY a.DLActualArrive DESC) LastDL

LEFT JOIN (SELECT PartnerPrimaryOrderID, NoteCode, NoteDate
FROM dbo.tagnet_AppointmentSPN_OrderNotes
WHERE Notecode IN ('1C','2C','3C','MC','1l','2l','3l','SI', 'SO')) as contact1
ON contact1.PartnerPrimaryOrderID = ord.PartnerPrimaryOrderID


WHERE cops.StatusCode = 'H'
AND cops.HICustomerNo in ('30006',
'30143',
'30182',
'30183'
)
AND ard.CurrentBalance IS NOT NULL
and ord.JobType = 'Delivery'
and cops.CompanyNumber = '6'
and cops.HIInvoiceDate >= '2023-01-01'
--and ord.PartnerPrimaryOrderID = '40U133243'

group BY
poh.PartnerPrimaryOrderID,
poh.Reference1,
cops.Reference,
dateadded,
onb.minob,
cops.DLActualDate,
cops.HIInvoiceDate,
cops2.TotalCharges,
--ard.CurrentBalance,
cops.HIInvoiceNo
--ord.JobRecID


ORDER BY cops.HIInvoiceNo





'''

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
recipients = ['user_f374a7@example.com','user_6bc0c8@example.com','user_81fd8f@example.com', 'user_31ca53@example.com']
#recipients = ['user_408400@example.com']
subject = "Customer Invoice Statement " + today.strftime('%m/%d/%y')
tabname = "InvoiceStatement"
body = "Hello,\n\n Attached is the FragilePak Invoicing Statement.\n\n Thank you!"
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