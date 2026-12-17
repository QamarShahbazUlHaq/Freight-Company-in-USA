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


summaryname = ('InExpress Not Scheduled After 3 Days '+ date.today().strftime('%m/%d/%y'))
name = 'InExpress Not Scheduled After 3 Days'
server = 'masked-server.example.local' 
database = 'tagnet' 
username = 'masked_user' 
password = '********'
sql = '''
     SELECT  re.Ndate as [RE Date], poh.PartnerPrimaryOrderID, poh.Reference1, poh.Reference2, ord.ServiceProviderID, JobType, ord.ServiceLevel, DLCity, dlstate [DLState], DLZipcode,
 --scheduled.sch,
scan.LastScanType as [Last Scan],
scan.deliverystatus as [Order Status]


    FROM 
    --[LV-REPORTING].[tagnet_reporting].[dbo].[analysis_registeredorders] as sc,
    dbo.tagnet_appointmentSPN_partnerorderheaders poh
    JOIN dbo.tagnet_appointmentSPN_orders ord ON ord.PartnerPrimaryOrderID = poh.PartnerPrimaryOrderID
    OUTER APPLY (SELECT DR.EventDate
            FROM dbo.tagnet_AppointmentDispatchSPN_DailyResources dr, 
            dbo.tagnet_AppointmentDispatchSPN_Job2Resource jr
            WHERE dr.ResourceID = jr.ResourceID
            AND ord.JobRecID =jr.JobRecID
            ) ScheduledFor
    LEFT JOIN (SELECT PartnerPrimaryOrderID, min(NoteDate) as Ndate
    FROM dbo.tagnet_AppointmentSPN_OrderNotes
    WHERE Notecode = 'RE'
    group by PartnerPrimaryOrderID) re
    ON re.PartnerPrimaryOrderID = poh.PartnerPrimaryOrderID

    /*left join( select orde.PartnerPrimaryOrderID, orde.DLActualArrive
    from dbo.tagnet_appointmentSPN_orders orde
    where orde.DLActualArrive is null) dl
    on dl.PartnerPrimaryOrderID = ord.PartnerPrimaryOrderID*/

outer apply (SELECT MAX(DR.EventDate) sch
FROM dbo.tagnet_AppointmentDispatchSPN_DailyResources dr, 
dbo.tagnet_AppointmentDispatchSPN_Job2Resource jr,
dbo.tagnet_appointmentSPN_Orders orde
WHERE dr.ResourceID = jr.ResourceID
AND orde.JobRecID =jr.JobRecID
and orde.partnerprimaryOrderID = ord.partnerprimaryOrderId) scheduled
    
    outer apply(select top 1 sc.LastScanType, sc.PartnerPrimaryOrderID, sc.deliverystatus
    from [LV-REPORTING].[tagnet_reporting].[dbo].[analysis_registeredorders] as sc
    where sc.PartnerPrimaryOrderID = poh.PartnerPrimaryOrderID) Scan
    
    WHERE ord.JobType IN('Delivery')
    and ScheduledFor.EventDate  is null
    and poh.partnerid = '1314'
    and cast(re.Ndate as date) <= cast(getdate()-3 as date)
    and scheduled.sch is null
   -- and DLActualArrive is null
    and ord.DLActualArrive is null
    and scan.lastscantype not in ('OutForDelivery')
    and ord.ServiceLevel not in ('Return')
    and scan.deliverystatus not in ('Delivered and Approved', 'Completed (NO POD)', 'LINEHAUL_RETURN', 'PODS Needed', 'Original Returned', 'Delivery Date Scheduled', 'Confirmed Returned', 'Claim Property Damage Resolved', 'Claim Rec’d', 'Claims', 'Disposition Needed', 'Claim Denied', 'Delivery Problems', 'Photos Needed' )
    and ord.PartnerPrimaryOrderID !='453U1971'

    
    GROUP BY  re.Ndate, ScheduledFor.EventDate, poh.PartnerPrimaryOrderID, scan.deliverystatus, ord.ServiceProviderID, JobType, ord.ServiceLevel, DLCity, dlstate, DLZipcode, poh.Reference1, poh.Reference2, ord.PartnerPrimaryOrderID, scan.LastScanType
    ORDER BY re.Ndate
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
recipients = ['user_f374a7@example.com', 'user_2cfee8@example.com','user_821fd2@example.com','user_554918@example.com','user_185a24@example.com','user_a988d9@example.com']

#recipients=['user_408400@example.com']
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
		print("No rows")
		wr.writerow(["There are no unscheduled orders older than three days"])
		#sys.exit()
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