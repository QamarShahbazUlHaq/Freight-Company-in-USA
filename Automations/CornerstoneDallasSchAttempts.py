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
custid = ('30187')
#fromdate = date.today() - timedelta(30)
#todate =  date.today()
sqlprocedure = "tagnet_Parker_SPNCustomerInvoiceDetails4"
sqlparams  =custid #[custid, fromdate, todate]
sql = '''




SELECT -- ord.[JobControlNumber],
     -- ,[PartnerID]
   --   ord.[PartnerPrimaryOrderID] as PRONum,
      poh.Reference1 [Tracking #],
      poh.Reference2,
      STUFF((SELECT ', '+ ref.reference
from tagnet_AppointmentSPN_PartnerOrderAdditionalReferences ref
where ref.PartnerPrimaryOrderID = ord.PartnerPrimaryOrderID
group by ref.partnerprimaryorderid, ref.reference FOR xml PATH ('')), 1, 1, '') [Additional References],
      ord.dlname,
      ord.dlcity,
      ord.dlstate,
      ord.dlzipcode
      ,[OrderState]
      ,[OrderStatus]
      ,[JobType]
      ,ord.[ServiceProviderID]
	  ,notes.counts as [Contacts]
--      ,cast(regs.schdate as date) as ScheduledDate
	 -- ,cast(a.EventDate as date) [Scheduled For]

 /*FROM tagnet.[dbo].[tagnet_AppointmentDispatchSPN_DailyResources] a
INNER JOIN [dbo].[tagnet_AppointmentDispatchSPN_Job2Resource] b
  ON a.[ResourceID] = b.[ResourceID]
INNER JOIN [dbo].[tagnet_AppointmentSPN_Orders] ord
  ON b.JobRecID = ord.JobRecID*/

  from [dbo].[tagnet_AppointmentSPN_Orders] ord


INNER JOIN  dbo.tagnet_AppointmentSPN_PartnerOrderHeaders Poh
ON Poh.PartnerPrimaryOrderID = Ord.PartnerPrimaryOrderID 
and poh.partnerid = ord.partnerid

  outer apply ( select note.partnerprimaryorderid, count(note.notecode)counts
  from dbo.tagnet_AppointmentSPN_OrderNotes note
  where note.partnerprimaryorderid = ord.PartnerPrimaryOrderID
   and note.notecode in ('1C', '2C', '3C', 'MC', 'BP')
   group by
   note.PartnerPrimaryOrderID

  ) notes

  

  where orderstatus = 'Ready to Schedule' and 
  jobtype = 'Delivery'and 
  ord.partnerid = ('304')
  and notes.counts > 3
  and ord.ServiceLevel != 'RETURN'
  and ord.dlstate != 'OH'
 
  --and cast(regs.schdate as date) is null
  group BY
  [OrderState]
--  ,ord.[PartnerPrimaryOrderID]
 -- ,ord.JobControlNumber
      ,[OrderStatus]
      ,[JobType]
      ,ord.[ServiceProviderID]
	  ,notes.counts
  --    ,cast(regs.schdate as date),
       ,poh.Reference1,
      poh.Reference2,
      ord.dlname,
      ord.dlcity,
      ord.dlstate,
      ord.dlzipcode

      --having count(notes.notecode) >= 3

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
recipients = ['user_17a4fe@example.com', 'user_4504c1@example.com', 'user_7a43fb@example.com']
#recipients = ['user_17a4fe@example.com''user_08dea1@example.com',]
subject = "Cornerstone Dallas Scheduling Attempts " + yesterday.strftime('%m/%d/%y')
tabname = "Attempts"
body = "Hello,\n\n Attached are the Scheduling Attempts.\n\n Thank you!"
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