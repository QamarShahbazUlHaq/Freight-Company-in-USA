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


summaryname = ('AM Scheduled Monday '+ date.today().strftime('%m/%d/%y'))
name = 'AMScheduledMonday'
server = 'masked-server.example.local' 
database = 'tagnet'
username = 'masked_user'
password = '********'

sql = '''
    SELECT ScheduledFor.EventDate, poh.PartnerPrimaryOrderID, ord.ServiceProviderID, JobType, ord.ServiceLevel, DLCity, dlstate [DLState], DLZipcode, ref.referencetype, ref.reference
    FROM dbo.tagnet_appointmentSPN_partnerorderheaders poh
    JOIN dbo.tagnet_appointmentSPN_orders ord ON ord.PartnerPrimaryOrderID = poh.PartnerPrimaryOrderID
    OUTER APPLY (SELECT DR.EventDate
            FROM dbo.tagnet_AppointmentDispatchSPN_DailyResources dr, 
            dbo.tagnet_AppointmentDispatchSPN_Job2Resource jr
            WHERE dr.ResourceID = jr.ResourceID
            AND ord.JobRecID =jr.JobRecID
            ) ScheduledFor

    OUTER APPLY (SELECT TOP 1 * 
            FROM [tagnet].[dbo].[tagnet_AppointmentSPN_PartnerOrderAdditionalReferences] POAR
            where POAR.PartnerPrimaryOrderID = ORD.PartnerPrimaryOrderID) REF

    WHERE ord.JobType IN('Delivery', 'Pickup')
    and CAST(ScheduledFor.EventDate as date) = cast(getdate()+3 as date)
    and RIGHT(ServiceProviderID, 3) IN('200','201','202','203','204','205')
    GROUP BY ScheduledFor.EventDate, poh.PartnerPrimaryOrderID, ord.ServiceProviderID, JobType, ord.ServiceLevel, DLCity, dlstate, DLZipcode, ref.referencetype, ref.reference
    ORDER BY ord.ServiceProviderID

    '''

csvfile = 'E:\\Python code\\files\\'+name+'.csv'
excelfile = 'E:\\Python code\\files\\'+name+'.xlsx'
workbook  = xlsxwriter.Workbook(excelfile)
workbook.close()
writer = pd.ExcelWriter(excelfile, engine='xlsxwriter')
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
recipients = ['user_8b390a@example.com', 'user_dc3ab7@example.com','user_8a9c12@example.com','user_20d835@example.com','user_47007c@example.com','user_aaf400@example.com', 'user_0aa22c@example.com', 'user_069acb@example.com']
#recipients = ['user_dc3ab7@example.com','user_20d835@example.com']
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
    w0.set_column('A:B', 21)
    w0.set_column('C:D', 14)
    w0.set_column('E:L', 13)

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