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
sqlprocedure = "tagnet_Parker_RatingPreformance"

# Files
csvfile = 'E:\\Python code\\files\\'+sqlprocedure+'.csv'
excelfile = 'E:\\Python code\\files\\'+sqlprocedure+'.xlsx'

# Email Info
smtp = 'smtp-relay.example.com'
port = 587
username = 'masked_user'
fromaddr = username
password = '********'
recipients = ['user_17a4fe@example.com']
#recipients = ['user_859376@example.com','user_16017a@example.com']
subject = "Rating Preformance "+ datetime.datetime.today().strftime('%m-%d')
body = "Hello,\n\n Attached are rating counts for the past 2 weeks."
attachmentname = 'RatingPreformance.xlsx'

class TagnetData:
	def __init__(self, server, database, username, password, sqlprocedure):
		self.server = server
		self.database = database
		self.username = username
		self.password = password
		self.sqlprocedure = sqlprocedure

	def StoredProcedure2Csv(self):
		cnxn = pyodbc.connect('DRIVER={ODBC Driver 17 for SQL Server};SERVER=' +
			self.server + ';DATABASE=' + self.database + ';UID=' + self.username + ';PWD=' + self.password)
		cursor = cnxn.cursor()
		cursor.execute("{CALL " + self.sqlprocedure + "}") 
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
	def __init__(self, csvfile, excelfile):
		self.csvfile = csvfile
		self.excelfile = excelfile

	def Excel(self):
		workbook  = xlsxwriter.Workbook(excelfile)
		workbook.close()
		writer = pd.ExcelWriter(excelfile, engine='xlsxwriter')
		workbook = writer.book

		format1 = workbook.add_format({'num_format': '0.00', 'bold': False})
		format2 = workbook.add_format({'num_format': '#,##0', 'bold': False})
		format3 = workbook.add_format({'num_format': '#,##0', 'bold': True, 'align': 'center'})
		format35 = workbook.add_format({'num_format': '#,##0', 'bold': True, 'align': 'left'})
		format36 = workbook.add_format({'num_format': '#,##0', 'bold': True, 'align': 'left','font_size':14})
		format4 = workbook.add_format({'num_format': 'mm/dd', 'bold': True, 'align': 'left','bg_color':'#B52121','font_color':'#FFFFFF'})

		df = pd.read_csv(csvfile, encoding='utf-8')
		Verifications = df[df['NameType'] == 'Verifications']
		Verifications = Verifications.drop(['NameType'], axis=1)
		Verifications = Verifications.set_index('username')
		Verifications = Verifications.append(Verifications.sum().rename('Total'))


		Verifications.to_excel(writer, sheet_name='Summary', index=False, header=False, startrow=4, startcol=2)
		worksheet = writer.sheets['Summary']
		worksheet.write("B2","Rating Preformance by User - 2wks Rolling",format36)
		worksheet.write("B4","Verifications",format4)

		for row_num, value in enumerate(Verifications.index):
			worksheet.write(row_num + 4,1, value, format35)
		worksheet.write("C4",(date.today() - timedelta(days = 1)),format4)
		worksheet.write("D4",(date.today() - timedelta(days = 2)),format4)
		worksheet.write("E4",(date.today() - timedelta(days = 3)),format4)
		worksheet.write("F4",(date.today() - timedelta(days = 4)),format4)
		worksheet.write("G4",(date.today() - timedelta(days = 5)),format4)
		worksheet.write("H4",(date.today() - timedelta(days = 6)),format4)
		worksheet.write("I4",(date.today() - timedelta(days = 7)),format4)
		worksheet.write("J4",(date.today() - timedelta(days = 8)),format4)
		worksheet.write("K4",(date.today() - timedelta(days = 9)),format4)
		worksheet.write("L4",(date.today() - timedelta(days = 10)),format4)
		worksheet.write("M4",(date.today() - timedelta(days = 11)),format4)
		worksheet.write("N4",(date.today() - timedelta(days = 12)),format4)
		worksheet.write("O4",(date.today() - timedelta(days = 13)),format4)
		worksheet.write("P4",(date.today() - timedelta(days = 14)),format4)
		worksheet.set_column('B:B', 20)


		ControlNumberEdits = df[df['NameType'] == 'Control Number Edits']
		ControlNumberEdits = ControlNumberEdits.drop(['NameType'], axis=1)
		ControlNumberEdits = ControlNumberEdits.set_index('username')
		ControlNumberEdits = ControlNumberEdits.append(ControlNumberEdits.sum().rename('Total'))


		ControlNumberEdits.to_excel(writer, sheet_name='Summary', index=False, header=False, startrow=15, startcol=2)
		
		worksheet.write("B15","Control Number Edits",format4)

		for row_num, value in enumerate(ControlNumberEdits.index):
			worksheet.write(row_num + 15,1, value, format35)
		worksheet.write("C15",(date.today() - timedelta(days = 1)),format4)
		worksheet.write("D15",(date.today() - timedelta(days = 2)),format4)
		worksheet.write("E15",(date.today() - timedelta(days = 3)),format4)
		worksheet.write("F15",(date.today() - timedelta(days = 4)),format4)
		worksheet.write("G15",(date.today() - timedelta(days = 5)),format4)
		worksheet.write("H15",(date.today() - timedelta(days = 6)),format4)
		worksheet.write("I15",(date.today() - timedelta(days = 7)),format4)
		worksheet.write("J15",(date.today() - timedelta(days = 8)),format4)
		worksheet.write("K15",(date.today() - timedelta(days = 9)),format4)
		worksheet.write("L15",(date.today() - timedelta(days = 10)),format4)
		worksheet.write("M15",(date.today() - timedelta(days = 11)),format4)
		worksheet.write("N15",(date.today() - timedelta(days = 12)),format4)
		worksheet.write("O15",(date.today() - timedelta(days = 13)),format4)
		worksheet.write("P15",(date.today() - timedelta(days = 14)),format4)

		InvociedFromBVR = df[df['NameType'] == 'Invoiced from BVR']
		InvociedFromBVR = InvociedFromBVR.drop(['NameType'], axis=1)
		InvociedFromBVR = InvociedFromBVR.set_index('username')
		InvociedFromBVR = InvociedFromBVR.append(InvociedFromBVR.sum().rename('Total'))

		InvociedFromBVR.to_excel(writer, sheet_name='Summary', index=False, header=False, startrow=26, startcol=2)

		worksheet.write("B26","Invoiced from BVR",format4)

		for row_num, value in enumerate(InvociedFromBVR.index):
			worksheet.write(row_num + 26,1, value, format35)
		worksheet.write("C26",(date.today() - timedelta(days = 1)),format4)
		worksheet.write("D26",(date.today() - timedelta(days = 2)),format4)
		worksheet.write("E26",(date.today() - timedelta(days = 3)),format4)
		worksheet.write("F26",(date.today() - timedelta(days = 4)),format4)
		worksheet.write("G26",(date.today() - timedelta(days = 5)),format4)
		worksheet.write("H26",(date.today() - timedelta(days = 6)),format4)
		worksheet.write("I26",(date.today() - timedelta(days = 7)),format4)
		worksheet.write("J26",(date.today() - timedelta(days = 8)),format4)
		worksheet.write("K26",(date.today() - timedelta(days = 9)),format4)
		worksheet.write("L26",(date.today() - timedelta(days = 10)),format4)
		worksheet.write("M26",(date.today() - timedelta(days = 11)),format4)
		worksheet.write("N26",(date.today() - timedelta(days = 12)),format4)
		worksheet.write("O26",(date.today() - timedelta(days = 13)),format4)
		worksheet.write("P26",(date.today() - timedelta(days = 14)),format4)


		writer.save()

def Main():
	x = TagnetData(tagserver, tagdatabase, tagusername, tagpassword, sqlprocedure)
	x.StoredProcedure2Csv()

	y = XlsxWriter(csvfile, excelfile)
	y.Excel()

	z = Email(smtp, port, username, password, fromaddr , recipients , subject , body , attachmentname)
	z.Email_data()

Main()