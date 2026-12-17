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
PartnerID = 2
ShipperNameLike = "%%Leisure Time%"
sqlprocedure = "tagnet_Parker_DeliveriesOutstanding"
sqlparams = [PartnerID, ShipperNameLike]

# Files
csvfile = 'E:\\Python code\\files\\'+sqlprocedure+'.csv'
excelfile = 'E:\\Python code\\files\\'+sqlprocedure+'.xlsx'

# Email Info
smtp = 'smtp-relay.example.com'
port = 25
fromaddr = 'user_6d686e@example.com'
recipients = ['user_17a4fe@example.com']
#recipients = ['user_00179b@example.com','user_2322c4@example.com','user_59864f@example.com']
subject = "HNRY Deliveries In Progress"
body = "Hello,\n\n Attached are the Leisure Time deliveries in progress and a summary of orders outstanding over ten days.\n\n Thank you!"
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
   cursor.execute("{CALL "+ self.sqlprocedure +" (?,?)}", self.params)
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
format6 = workbook.add_format({'num_format': '#,##0.00%', 'bold': False})
format7 = workbook.add_format({'num_format': '#,##0', 'bold': True, 'align': 'Left', 'border':False})

df = pd.read_csv(csvfile, encoding='utf-8')
df['OrderStatus'].replace('YRC Pending Reconsignment','Pending Reconsignment',inplace=True)
df['OrderStatus'].replace('YRC Disposition Needed','Disposition Needed',inplace=True)
df['OrderStatus'].replace('YRC Resolved','Resolved',inplace=True)

#Summary Tab

df2 = df[df['Days Since Pickup'] >= 11]
df2 = df2[df2['OrderStatus'].isin(['Dock Search','Delivery Problems','Ready to Schedule','Resources Needed','Delivery Date Scheduled','Ready For Delivery'])]
df2 = df2[df2['CP'] == 0]
df2 = df2[~df2['Zone'].isin(['YY','ZZ','G','F','E','D'])]

pivot = pd.pivot_table(df2, index=['OrderStatus'],
    values=['PartnerPrimaryOrderID', 'Days Since Pickup'],
    aggfunc={
    'PartnerPrimaryOrderID':'count',
    'Days Since Pickup': np.mean},
    margins=True)

#print(pivot)

pivot.to_excel(writer, sheet_name='Delivery in Progress Over 10', index=False, header=False, startrow=5, startcol=2)
worksheet2 = writer.sheets['Delivery in Progress Over 10']

worksheet2.set_column('B:B', 37, format1)
worksheet2.set_column('C:C', 20, format1)
worksheet2.set_column('D:D', 17, format4)

worksheet2.write('B5', "Order Status", format7)
worksheet2.write('C5', "Average Days Over 10", format3)
worksheet2.write('D5', "Orders Over 10", format3)

for row_num, value in enumerate(pivot.index):
worksheet2.write(row_num + 5,1, value, format1)

worksheet2.write('B3', "Percent of Orders Over 10 days in Transit", format7)

Uncontrollable = df2[df2['OrderStatus'].isin(['Pending Reconsignment','Disposition Needed'])]

Countall = df['PartnerPrimaryOrderID'].count()
Countover10 = df2['PartnerPrimaryOrderID'].count()
Countuncontrollable = Uncontrollable['PartnerPrimaryOrderID'].count()


Percentoverten = Countover10/float(Countall)
PercentovertenInTransit = (Countover10-Countuncontrollable)/float(Countall)
worksheet2.write('C3', PercentovertenInTransit, format6)
#print(Countall)
#print(Countover10)
#print(Percentoverten)

#All Tab
df.to_excel(writer, sheet_name=subject, index=False, header=False, startrow=1)

#Excel Formatting
worksheet = writer.sheets[subject]
for col_num, value in enumerate(df.columns.values):
worksheet.write(0, col_num, value, format3)
worksheet.set_column('A:A', 18)
worksheet.set_column('B:B', 23)
worksheet.set_column('C:C', 22)
worksheet.set_column('D:D', 26)
worksheet.set_column('E:E', 13)
worksheet.set_column('F:F', 9)
worksheet.set_column('G:G', 9)
worksheet.set_column('H:H', 9)
worksheet.set_column('I:I', 30)
worksheet.set_column('J:J', 25)
worksheet.set_column('K:K', 9)
worksheet.set_column('L:L', 9)
worksheet.set_column('M:O', 12)
worksheet.set_column('P:P', 16)




writer.save()

def Main():
x = TagnetData(tagserver, tagdatabase, tagusername, tagpassword, sqlprocedure , sqlparams)
x.StoredProcedure2Csv()

y = XlsxWriter(csvfile, excelfile)
y.Excel()

z = Email(smtp, port, fromaddr , recipients , subject , body , attachmentname)
z.Email_data()

Main()