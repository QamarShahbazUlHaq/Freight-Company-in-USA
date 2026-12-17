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
sqlprocedure = "tagnet_SPNReporting_PerfectPartnerReportActiveFilter"



# Files
csvfile = 'E:\\Python code\\files\\'+sqlprocedure+'.csv'
excelfile = 'E:\\Python code\\files\\'+sqlprocedure+'.xlsx'
#Date Variables 
today = date.today()


# Email Info
smtp = 'smtp-relay.example.com'
port = 25
username = 'masked_user'
fromaddr = username
password = '********'
recipients = ['user_17a4fe@example.com', 'user_17a4fe@example.com', 'user_dc3ab7@example.com', 'user_70530b@example.com','user_156395@example.com','user_1b84ec@example.com',
'user_cbe3e4@example.com', 'user_84cbdc@example.com', 'user_19228e@example.com', 'user_53b6c3@example.com', 'user_75a575@example.com', 'user_635c7e@example.com',
'user_c4adbb@example.com', 'user_5a388a@example.com']
#recipients = ['user_17a4fe@example.com']
subject = "Perfect Partner Report For Crossdocks " + today.strftime('%m/%d/%y')
body = ""
attachmentname = subject+'.xlsx'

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
		cursor.execute("{CALL "+ self.sqlprocedure+"}") 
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
		#server.starttls()
		#server.login(fromaddr, password)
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

		df2 = df[['ServiceProviderID','OrderStatus','NumberOfDays','JobType']]

		xd= ['CA099', 'GA099', 'IN099', 'PA099', 'TX099', 'CA032', 'NC014']


		df2 = df2[df2['ServiceProviderID'].isin(xd)]
		print(df2)

		#filtered = filter(lambda sq: sq['CA099', 'GA099', 'IN099', 'PA099', 'TX099', 'UT001', 'WA001','CA032', 'NC014'], 'ServiceProviderID')

		df2['left'] = df2['OrderStatus'].str[:16]
		df2['Resources Needed'] = df2['left'].isin(['Resources Needed'])
		df2['Resources Needed'] = df2['Resources Needed'].replace({True: 1, False: 0})

		df2['PODS Needed'] = df2['OrderStatus'].isin(['PODS Needed'])
		df2['PODS Needed'] = df2['PODS Needed'].replace({True: 1, False: 0})

		df2['Delivery Date Scheduled'] = df2['OrderStatus'].isin(['Delivery Date Scheduled'])
		df2['Delivery Date Scheduled'] = df2['Delivery Date Scheduled'].replace({True: 1, False: 0})

		df2['Dock Search'] = df2['OrderStatus'].isin(['Dock Search'])
		df2['Dock Search'] = df2['Dock Search'].replace({True: 1, False: 0})

		df2['Ready For Delivery'] = df2['OrderStatus'].isin(['Ready For Delivery'])
		df2['Ready For Delivery'] = df2['Ready For Delivery'].replace({True: 1, False: 0})

		df2['Overage & Shortage'] = df2['OrderStatus'].isin(['Overage & Shortage'])
		df2['Overage & Shortage'] = df2['Overage & Shortage'].replace({True: 1, False: 0})

		df2['Photos Needed - PR'] = df2['OrderStatus'].isin(['Photos Needed - Packaged Return'])
		df2['Photos Needed - PR'] = df2['Photos Needed - PR'].replace({True: 1, False: 0})

		df2['Photos Needed'] = df2['OrderStatus'].isin(['Photos Needed'])
		df2['Photos Needed'] = df2['Photos Needed'].replace({True: 1, False: 0})

		df2['Returns Needing Onboard'] = df2['OrderStatus'].isin(['Returns Needing Onboard'])
		df2['Returns Needing Onboard'] = df2['Returns Needing Onboard'].replace({True: 1, False: 0})

		df2['Unload Required'] = df2['OrderStatus'].isin(['Unload Required'])
		df2['Unload Required'] = df2['Unload Required'].replace({True: 1, False: 0})

		df2['Deluxing Required'] = df2['OrderStatus'].isin(['Deluxing Required'])
		df2['Deluxing Required'] = df2['Deluxing Required'].replace({True: 1, False: 0})

		#df2['Load Required'] = df2['OrderStatus'].isin(['Load Required'])
		#df2['Load Required'] = df2['Load Required'].replace({True: 1, False: 0})

		df2['left2'] = df2['OrderStatus'].str[:13]
		df2['Load Required'] = df2['left2'].isin(['Load Required'])
		df2['Load Required'] = df2['Load Required'].replace({True: 1, False: 0})

		df2['Onboard Required'] = df2['OrderStatus'].isin(['Onboard Required'])
		df2['Onboard Required'] = df2['Onboard Required'].replace({True: 1, False: 0})


		#Returns Waiting for Pick Up
		df2['Returns Waiting for Pick Up'] = df2['OrderStatus'].isin(['Returns Waiting for Pick Up'])
		df2['Returns Waiting for Pick Up'] = df2['Returns Waiting for Pick Up'].replace({True: 1, False: 0})

		df2['Count'] = df2['OrderStatus'].isin(['NULL'])
		df2['Count'] = df2['Count'].replace({True: 1, False: 1})

		df2['Avgerage Days'] = df2['NumberOfDays']

		pivotsummary = pd.pivot_table(df2,
			index= 'ServiceProviderID',
			values=[
			'Avgerage Days',
			'Count',
			'Resources Needed',
			'PODS Needed',
			'Delivery Date Scheduled',
			'Dock Search',
			'Ready For Delivery',
			'Overage & Shortage',
			'Photos Needed - PR',
			'Photos Needed',
			'Returns Needing Onboard',
			'Unload Required',
			'Deluxing Required',
			'Onboard Required',
			'Load Required',
			'Returns Waiting for Pick Up'],
			aggfunc={
			'Avgerage Days':np.mean,
			'Count': 'count',
			#'ServiceProviderID':np.sum,
			'Resources Needed':np.sum,
			'PODS Needed':np.sum,
			'Delivery Date Scheduled':np.sum,
			'Dock Search':np.sum,
			'Ready For Delivery':np.sum,
			'Overage & Shortage':np.sum,
			'Photos Needed - PR':np.sum,
			'Photos Needed':np.sum,
			'Returns Needing Onboard':np.sum,
			'Unload Required':np.sum,
			'Deluxing Required':np.sum,
			'Onboard Required':np.sum,
			'Load Required':np.sum,
			'Returns Waiting for Pick Up':np.sum},
			margins= True,
			dropna=False,
			margins_name= 'Total'
			)
		#print(pivotsummary)
		pivotsummary.to_excel(writer, sheet_name="Summary", index=False, header=False, startrow=2, startcol=1)
		worksheet1 = writer.sheets["Summary"]
		for col_num, value in enumerate(pivotsummary.columns.values):
			worksheet1.write(1, col_num + 1, value, format3)
		for row_num, value in enumerate(pivotsummary.index):
			worksheet1.write(row_num + 2,0, value, format3)
		
		worksheet1.write(0,0, "Perfect Partner")
		worksheet1.set_column('B:B', 14, format3)
		worksheet1.set_column('D:D',23)
		worksheet1.set_column('E:E',17)
		worksheet1.set_column('F:F',11)
		worksheet1.set_column('G:G',13)
		worksheet1.set_column('H:H',18)
		worksheet1.set_column('I:I',13)
		worksheet1.set_column('J:J',14)
		worksheet1.set_column('K:K',18)
		worksheet1.set_column('L:L',17)
		worksheet1.set_column('M:M',17)
		worksheet1.set_column('N:N',23)
		worksheet1.set_column('O:O',15)
		worksheet1.set_column('P:P',15)
		worksheet1.freeze_panes(2, 1)


		df.to_excel(writer, sheet_name="Data", index=False, header=False, startrow=1)

		#Excel Formatting
		worksheet = writer.sheets["Data"]
		for col_num, value in enumerate(df.columns.values):
			worksheet.write(0, col_num, value, format3)
		#worksheet.set_column('A:S', 14)
		#worksheet.set_column('U:AA', 12.5, format5)
		#worksheet.set_column('V:X', 12.5)
		worksheet.set_column('A:A',25)
		worksheet.set_column('B:B',40)
		worksheet.set_column('C:C',12)
		worksheet.set_column('D:D',16)
		worksheet.set_column('E:E',42)
		worksheet.set_column('F:F',25)
		worksheet.set_column('G:G',10)
		worksheet.set_column('H:H',14)
		worksheet.set_column('I:I',9)
		worksheet.set_column('J:J',14)


		writer.save()
		#print(pivotsummary)

def Main():
	status = 'Building'
	print(status)



	x = TagnetData(tagserver, tagdatabase, tagusername, tagpassword, sqlprocedure)
	x.StoredProcedure2Csv()

	status = 'StoredProcedure2Csv'
	print(status)

	y = XlsxWriter(csvfile, excelfile)
	y.Excel()

	status = 'XlsxWriter'
	print(status)

	z = Email(smtp, port, username, password, fromaddr , recipients , subject , body , attachmentname)
	z.Email_data()

	status = 'Email'
	print(status)


Main()