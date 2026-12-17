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

#Date Variables 
today = date.today()


if today.weekday() == 0:
	yesterday = today - timedelta(days=3)
else:
	yesterday = today - timedelta(days=1)

# SQL Variables
custid = '30021'
#fromdate = date.today() - timedelta(30)
#todate =  date.today()
File_name = "time_on_site"
sqlparams = custid #[custid, fromdate, todate]

print (f"Using following dates {yesterday.strftime('%Y-%m-%d')}")

sql = f'''

SELECT o.PartnerPrimaryOrderId as PRO
,o.servicelevel as ServiceLevel
,o.ServiceProviderID
,o.DLname
,o.DLCity
,o.DLState
,c.[TimeInMinutes] Actual
,f.TimeInMinutes Allowed
,c.[ValidationStatus]
,c.[ProcessedAt]
,a.AccessorialQty
,a.AccessorialRevenueAmount
,a.AccessorialCostAmount
,a.AccessorialInternalNote
-- ,o.BillingStatusCode
FROM [tagnet].[dbo].[RAQ_Accessorial_TimeOnSite_Cache] c
inner join tagnet_AppointmentSPN_Orders o on c.Jobrecid = o.jobrecid
inner join tagnet_SPNRating_TimeOnSite t on o.partnerid = t.partnerid and
t.isenabled = 1
inner join edemand.PartnerServiceLevelsWithAdditionalTime f on o.partnerid =
f.partnerid and o.servicelevel = f.servicelevel
left join tagnet_AppointmentSPN_OrderAccessorials a on c.JobRecId = a.JobRecId and
a.AccessorialCode = 'Time on site'
where c.processedat > '{yesterday.strftime('%Y-%m-%d')} 00:00:00'
and c.processedat <= '{today.strftime('%Y-%m-%d')} 23:59:59'
order by 7 desc

'''

# Files
csvfile = 'E:\\Python code\\files\\'+File_name+'.csv'
excelfile = 'E:\\Python code\\files\\'+File_name+'.xlsx'

# Email Info
smtp = 'smtp-relay.example.com'
port = 25
fromaddr = 'user_6d686e@example.com'

recipients = ['user_9752a4@example.com','user_a988d9@example.com','user_bdc19e@example.com','user_b273b6@example.com',
			  'user_dc3ab7@example.com','user_859376@example.com','user_a09ab1@example.com',
			  'user_5c110e@example.com','user_dcfe47@example.com','user_66df3b@example.com','user_4b733a@example.com','user_3d5382@example.com']
			  

subject = "Daily Extra Time on Site report"
tabname = "invoicedetail"
body = ""
attachmentname = subject+'.xlsx'

class TagnetData:
	def __init__(self, server, database, username, password, File_name,params):
		self.server = server
		self.database = database
		self.username = username
		self.password = password
		self.File_name = File_name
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
		worksheet.set_column('A:F', 16)
		worksheet.set_column('G:G', 25)
		worksheet.set_column('H:J', 16)
		worksheet.set_column('K:K', 20)
		#worksheet.set_column('V:X', 12.5)


		writer.save()

def Main():
	x = TagnetData(tagserver, tagdatabase, tagusername, tagpassword, File_name , sqlparams)
	x.StoredProcedure2Csv()

	y = XlsxWriter(csvfile, excelfile)
	y.Excel()

	z = Email(smtp, port, fromaddr , recipients , subject , body , attachmentname)
	z.Email_data()

Main()