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


summaryname = ('Order States By Day ')
name = ('Summary' )

server = 'masked-server.example.local' 
database = 'tagnet' 
username = 'masked_user' 
password = '********'

sql = '''
 

DECLARE @StartDate datetime
DECLARE @Table table (LogDate date, Username varchar(50), OState varchar(50));

--Set  @StartDate = GETDATE()-1

INSERT INTO @Table
SELECT
-- top 10

CONVERT(date,LogDate) as LogDate
,uname.UserName

, (CASE WHEN sname.StateName IS NULL THEN sid.StateName ELSE sname.StateName END) [State]
 FROM tagnet_AppointmentSPN_AuditLog aud
OUTER APPLY (SELECT top 1 * FROM tagnet_AppointmentSPN_OrderStates WHERE

aud.LogText like '%'+StateName+'%' OR aud.LogText like '%Delivery Problem%'
) sname
OUTER APPLY (SELECT top 1 * FROM tagnet_AppointmentSPN_OrderStates WHERE aud.LogText like '%'+CONVERT(varchar(3),StateID)+'%') sid

OUTER APPLY (SELECT top 1 usr.UserName FROM tagnet_Users usr
   
 WHERE CHARINDEX(usr.UserName,SUBSTRING(aud.LogText,1, LEN(usr.UserName)),0) > 0
AND UserClass IN ('ADM', 'SPN')) uname

WHERE aud.LogCode = 'State Change'
AND LogDate >= cast(GETDATE()-1 as date)
and logdate < cast(GetDate() as date);


SELECT tbl.*, COUNT(*) NumOf FROM @Table tbl
INNER JOIN tagnet_UserPagePermissions perm on tbl.UserName = perm.userName AND perm.pageID = 'ASP.AppointmentSPN_OrderStatus_aspx'
GROUP BY LogDate, tbl.Username, OState;
  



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
recipients = ['user_17a4fe@example.com']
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
    part.set_payload(open(excelfile, 'rb').read())
    encoders.encode_base64(part)
    part.add_header('Content-Disposition', 'attachment; filename=' + name + '.xlsx')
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