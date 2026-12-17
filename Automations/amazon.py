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
from email.MIMEMultipart import MIMEMultipart
from email.MIMEBase import MIMEBase
from email.MIMEText import MIMEText
from email import encoders

# Tagnet
server = 'masked-server.example.local' 
database = 'tagnet'
username2 = 'masked_user'
password2 = '********'

sql = '''DECLARE @CustID int
SET @CustID = '22041'

SELECT --TOP 10 
--HIInvoiceDate,
CAST(HIInvoiceDate as date),
ControlNumber, 
CustomerName, 
PUName, 
DLName, 
DLCity, 
DLState,
SUM(RateAmount01) as [Amount1],
SUM(RateAmount02) as [Amount2],
SUM(RateAmount03) as [Amount3],
SUM(RateAmount04) as [Amount4],
SUM(RateAmount05) as [Amount5],
SUM(RateAmount06) as [Amount6],
SUM(RateAmount07) as [Amount7],
SUM(RateAmount08) as [Amount8],
SUM(RateAmount09) as [Amount9],
SUM(RateAmount10) as [Amount10],
SUM(RateAmount11) as [Amount11]



FROM dbo.tagnet_COPS_OrderFile

WHERE CustomerNumber = @CustID
AND DATEPART(m, HIInvoiceDate) = DATEPART(m, DATEADD(m, -1, GETDATE()))
AND DATEPART(yyyy, HIInvoiceDate) = DATEPART(yyyy, DATEADD(m, -1, GETDATE()))
--And StatusCode = 'H'

AND HIInvoiceNo != '99999999'

AND DLState = 'WA'

GROUP BY
HIInvoiceDate,
ControlNumber, 
CustomerName, 
PUName, 
DLName, 
DLCity, 
DLState'''

# SQL Variables
##fromdate = date.today() - timedelta(30)
#todate =  date.today()
#sqlprocedure = "tagnet_Parker_SPNCustomerInvoiceDetails4"
#sqlparams = custid #[custid, fromdate, todate]

filename = 'WorkbookData'

# Files
csvfile = 'C:\\Users\\user\\Documents\\Python Automations\\Files\\'+filename+'.csv'
excelfile = 'C:\\Users\\user\\Documents\\Python Automations\\Files\\'+filename+'.xlsx'
#Date Variables 
today = date.today()
#yesterday = today - timedelta(days=1)
#eightdaysago = yesterday - timedelta(days=6)


# Email Info
smtp = 'smtp-relay.example.com'
port = 25
fromaddr = 'user_6d686e@example.com'
#recipients = ['user_17a4fe@example.com']
subject = "Month Data"
body = "Hello,\n\n Attached are the orders that were delivered and billed last month"
attachmentname = subject+'.xlsx'




class TagnetData:
	def __init__(self, server, database, username, password, sql):
		self.server = server
		self.database = database
		self.username = username
		self.password = password
		#self.sqlprocedure = sqlprocedure
		#self.params = params
		self.sql = sql 

	def StoredProcedure2Csv(self):
		cnxn = pyodbc.connect('DRIVER={ODBC Driver 13 for SQL Server};SERVER=' +
			self.server + ';DATABASE=' + self.database + ';UID=' + self.username + ';PWD=' + self.password)
		cursor = cnxn.cursor()
		cursor.execute(self.sql) 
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

		tabname = 'data'



		df0 = pd.read_csv(csvfile, encoding='utf-8')
		df=df0(['Amount1']).sum()
		print(df)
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
	x = TagnetData(server, database, username2, password2, sql)
	x.StoredProcedure2Csv()

	y = XlsxWriter(csvfile, excelfile)
	y.Excel()

	#z = Email(smtp, port, fromaddr , recipients , subject , body , attachmentname)
	#z.Email_data()

Main()