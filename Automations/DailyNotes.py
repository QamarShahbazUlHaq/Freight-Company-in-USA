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


summaryname = ('Daily Notes ')
name = ('Notes By Username' )
server = 'masked-server.example.local' 
database = 'tagnet' 
username = 'masked_user' 
password = '********'
sql = '''
 


select 
uname.UserName,
cast(uname.NoteDate as date) as edate,
--aude.ltex,
count (distinct uname.PartnerPrimaryOrderId) as cpro,
uname.PartnerPrimaryOrderID,
uname.PartnerID
--uname.Note

from dbo.tagnet_AppointmentSPN_OrderNotes uname

/*inner join (select SUBSTRING(aud.LogText,1, charindex(aud.LogText,':')) as ltex
from tagnet_AppointmentSPN_AuditLog aud) aude
on aude.ltex = uname.username*/


inner join dbo.tagnet_Users usr
on usr.username = uname.Username

INNER JOIN tagnet_UserPagePermissions perm on uname.UserName = perm.userName

where uname.NoteDate >= cast(getdate()-1 as date) 
and uname.NoteDate < cast(getdate() as date)

and uname.Username not in ('GLORIA', 'Progistics', 'TAGNET', 'AAFES', 'ASN', 'abbyson1', 'CyFrtClub', 'CYMAX2020')

--and uname.username = 'masked_user'


group by

uname.PartnerPrimaryOrderID,
uname.username,
cast(uname.NoteDate as date),
uname.PartnerID
order by 
cast(uname.NoteDate as date) desc


  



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
port2 = 25
fromaddr = 'user_6d686e@example.com'
recipients = ['user_17a4fe@example.com', 'user_af9079@example.com','user_927909@example.com','user_9479d4@example.com','user_17a4fe@example.com',
			   'user_dc3ab7@example.com','user_36dd03@example.com','user_09598d@example.com','user_4b733a@example.com', 'user_bdc19e@example.com',
				 'user_bfe7b8@example.com', 'user_3005ca@example.com','user_7c3681@example.com','user_46de44@example.com','user_8799e9@example.com','user_2b1649@example.com','user_967820@example.com']
#recipients = ['user_17a4fe@example.com']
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
    w0.set_column('A:B', 27)
    w0.set_column('C:D', 27)
    w0.set_column('E:S', 28)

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
    text = msg.as_string()
    server.sendmail(fromaddr, recipients, text)
    server.quit()

def main():
    StoredProcedure2Csv()
    ExcelTabs()
    email_data()

main()