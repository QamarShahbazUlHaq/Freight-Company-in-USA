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
custid = '30194'
#fromdate = date.today() - timedelta(30)
#todate =  date.today()
sqlprocedure = "tagnet_Parker_SPNCustomerInvoiceDetails4"
sqlparams = custid #[custid, fromdate, todate]
 
# Files
csvfile = 'E:\\Python code\\files\\'+sqlprocedure+'.csv'
excelfile = 'E:\\Python code\\files\\'+sqlprocedure+'.xlsx'
#Date Variables 
today = date.today()
yesterday = today - timedelta(days=1)
yesterday2 = today - timedelta(days=2)
eightdaysago = yesterday - timedelta(days=15)

# Email Info
smtp = 'smtp-relay.example.com'
port = 25
fromaddr = 'user_b3a797@example.com'
recipients = ['user_5c110e@example.com']
#recipients = ['user_17a4fe@example.com', '']
#recipients = ['user_eedb7e@example.com','user_837b7d@example.com','user_17a4fe@example.com','user_f374a7@example.com', 'user_6b0e1d@example.com', 'user_4d26ea@example.com', 'user_785bb3@example.com', 'user_17a4fe@example.com', 'user_32d232@example.com']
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
		cursor.execute("{CALL "+ self.sqlprocedure +" (?)}", self.params) 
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
		server.starttls()
		server.login(fromaddr, password)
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