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


today = date.today()
yesterday = today - timedelta(days=1)
startdate = yesterday - timedelta(days=9)
enddate = yesterday - timedelta(days=3)


summaryname = ('FCP Rescheduling Report '+ date.today().strftime('%Y%m%d'))
name = ('Data ' + date.today().strftime('%Y%m%d'))
server = 'masked-server.example.local' 
database = 'tagnet' 
username = 'masked_user' 
password = '********'
sql = '''
 


SELECT
--'Notes' [Type],

fc.ServiceProviderID [FCP],
ordnotes.PartnerPrimaryOrderID,
ordnotes.notecode [Notecode],
--ordnotes.note,
--ordnotes.PartnerID,
--isnull(masp.MasterPartnerName, partners.PartnerName) as [Customer],


--fc.ServiceProviderID [Fc],
count(DISTINCT ordnotes.PartnerPrimaryOrderID) as [Count],
CAST(ordnotes.notedate as Date) [Date]

FROM dbo.tagnet_appointmentSPN_ordernotes ordnotes

left join dbo.tagnet_AppointmentSPN_partnerid2masterpartner as masp
on masp.PartnerID = ordnotes.PartnerID
left join dbo.tagnet_AppointmentSPN_Partners as partners
on partners.PartnerID = ordnotes.PartnerID

outer apply (select top 1 serviceproviderID
from dbo.tagnet_AppointmentSPN_Orders as fc
where fc.partnerprimaryorderID = ordnotes.PartnerPrimaryOrderID
and jobtype = 'Delivery'
AND fc.ServiceProviderID NOT IN (
SELECT ServiceProviderID FROM tagnet_AppointmentSPN_ServiceProviders
WHERE ISNULL(MasterSPCode, '' ) <> ''
) ) fc

WHERE NoteCode IN('SR','TB','NC')
AND CAST(ordnotes.notedate as date) >= cast(getdate()-2 as date)
AND CAST(ordnotes.notedate as date) <= cast(getdate()-2 as date)
GROUP BY
ordnotes.notecode,
CAST(ordnotes.notedate as date),
--ordnotes.note,
fc.ServiceProviderID,
ordnotes.PartnerPrimaryOrderID
--ordnotes.username,
--ordnotes.PartnerID,
--masp.MasterPartnerName,
--partners.PartnerName

UNION

select
' ',
'TOTAL CNT: ',
ordnotes.notecode [Notecode],
count(DISTINCT ordnotes.PartnerPrimaryOrderID) as [Count],
CAST(ordnotes.notedate as Date) [Date]


FROM dbo.tagnet_appointmentSPN_ordernotes ordnotes

WHERE NoteCode IN('SR','TB','NC')
AND CAST(ordnotes.notedate as date) >= cast(getdate()-2 as date)
AND CAST(ordnotes.notedate as date) <= cast(getdate()-2 as date)

group by
ordnotes.notecode,
CAST(ordnotes.notedate as Date)

order by FCP desc




  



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
recipients = ['user_17a4fe@example.com','user_70530b@example.com', 'user_dc3ab7@example.com', 'user_a988d9@example.com', 'user_284041@example.com', 'user_aa9f3d@example.com']
#recipients = []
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
    text = msg.as_string()
    server.sendmail(fromaddr, recipients, text)
    server.quit()

def main():
    StoredProcedure2Csv()
    ExcelTabs()
    email_data()

main()