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


summaryname = ('Scheduled Deliveries ')
name = ('Scheduled Deliveries ' + date.today().strftime('%Y%m%d'))
server = 'masked-server.example.local' 
database = 'tagnet' 
username = 'masked_user' 
password = '********'
sql = '''
 


SELECT ORD.partnerprimaryorderid,
ord.ServiceProviderID [FC],
'MA' [Type],
AL.LogDate [ScheduledOn],
CAST(DR.EventDate as date) [ScheduledFor]
FROM dbo.tagnet_AppointmentDispatchSPN_DailyResources dr,
dbo.tagnet_AppointmentDispatchSPN_Job2Resource jr,
dbo.tagnet_AppointmentSPN_AuditLog AL,
dbo.tagnet_AppointmentSPN_Orders ORD

WHERE dr.ResourceID = jr.ResourceID
AND ord.JobRecID =jr.JobRecID
AND ord.JobRecID = AL.JobRecID
and LogText like '%to Delivery Date Scheduled%'
and LogCode = 'save'
and LogDate > GETDATE()-1
and LogDate <= GETDATE()

AND ord.ServiceProviderID IN( 'NY023', 'NY024')

GROUP BY
ORD.partnerprimaryorderid,
ord.ServiceProviderID,
AL.LogDate,
CAST(DR.EventDate as date)

UNion all

SELECT so.PartnerPrimaryOrderID, FC.ServiceProviderID [FC], Notecode [Type], NoteDate [ScheduledOn],  CAST(substring(note, charindex('Scheduler on ', note)+13, 11) as datE) [ScheduledFor]
FROM dbo.tagnet_AppointmentSPN_OrderNotes so

OUTER APPLY (SELECT TOP 1 ServiceProviderID
FROM dbo.tagnet_appointmentSPN_Orders ord
WHERE jobtype = 'Delivery'
AND ord.PartnerPrimaryOrderID  = so.PartnerPrimaryOrderID
) FC

WHERE Notecode = 'SO'
and notedate  > GETDATE()-1
and notedate  <= GETDATE()
AND FC.ServiceProviderID IN( 'NY023', 'NY024')

GROUP BY
so.PartnerPrimaryOrderID,
FC.ServiceProviderID,
Notecode,
NoteDate,  
note


order by 4


  



    '''

csvfile = 'E:\\Python code\\files\\'+name+'.csv'
excelfile = 'E:\\Python code\\files\\'+name+'.xlsx'
workbook  = xlsxwriter.Workbook(excelfile)
workbook.close()
writer = pd.ExcelWriter(excelfile, engine='xlsxwriter')
#writer2 = csv.DictWriter(csvfile, engine = 'xlswriter')
workbook = writer.book
format1 = workbook.add_format({'num_format': '0.00', 'bold': False})
format2 = workbook.add_format({'num_format': '#,##0', 'bold': False})
format3 = workbook.add_format({'num_format': '#,##0', 'bold': True, 'align': 'Left'})
format4 = workbook.add_format({'num_format': '#,##0.00%', 'bold': False})
format5 = workbook.add_format({'num_format': '$#,##0.00', 'bold': False})
format6 = workbook.add_format({'num_format': 'mm/dd/yy'})

smtp2 = 'smtp-relay.example.com'
port2 = 587
fromaddr = 'user_d01ec9@example.com'
password2 = '********'
#recipients = ['user_17a4fe@example.com']
recipients = ['user_8898ea@example.com','user_235923@example.com','user_d46a2a@example.com', 'user_39d689@example.com']
subject = summaryname

def StoredProcedure2Csv():

	cnxn = pyodbc.connect('DRIVER={ODBC Driver 17 for SQL Server};SERVER='+server+';DATABASE='+database+';UID='+username+';PWD='+ password)
	cursor = cnxn.cursor()
	cursor.execute(sql) 

	columns = [column[0] for column in cursor.description]
	rows = cursor.fetchall()

    #.decode("utf-8")
	cursor.close()

	my_file = open(csvfile, 'wb')
	wr = csv.writer(my_file)
	wr.writerow(columns)

	if not rows:
		sys.exit()
	else:
		for row in rows:
			wr.writerow(row)

def ExcelTabs():
    workbook  = xlsxwriter.Workbook(excelfile)
    workbook.close()
    writer = pd.ExcelWriter(excelfile, engine='xlsxwriter',datetime_format='mmm d yyyy hh:mm:ss', date_format='mmmm dd yyyy')
    workbook = writer.book
    df = pd.read_csv(csvfile, encoding='utf-8')
    df.to_excel(writer, sheet_name = 'Orders', index=False, encoding='utf-8')


    w0 = writer.sheets['Orders']
    w0.set_column('A:B', 21)
    w0.set_column('C:D', 21)
    w0.set_column('E:M', 24)

    writer.save()

def email_data():

    msg = MIMEMultipart()
    msg['From'] = fromaddr
    msg['To'] = ', '.join(recipients)
    msg['Subject'] = subject
    part = MIMEBase('application', 'octet-stream')
    part.set_payload(open(csvfile, 'rb').read())
    encoders.encode_base64(part)
    part.add_header('Content-Disposition', 'attachment; filename=' + name + '.csv')
    msg.attach(part)

    server = smtplib.SMTP(smtp2, port2)
   # server.starttls()
   # server.login(fromaddr, password2)
    text = msg.as_string()
    server.sendmail(fromaddr, recipients, text)
    server.quit()

def main():
    StoredProcedure2Csv()
    ExcelTabs()
    email_data()

main()