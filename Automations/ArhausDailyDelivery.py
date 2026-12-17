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


summaryname = ('Arhaus Daily Delivery Report '+ date.today().strftime('%Y%m%d'))
name = ('ArhausDailyDeliveryReport_' + date.today().strftime('%Y%m%d%hh%mm'))
server = 'masked-server.example.local' 
database = 'tagnet' 
username = 'masked_user' 
password = '********'
sql = '''
 


SELECT

orders.JobControlNumber,
sps.SPPhysicalCity + ', ' + sps.SPPhysicalState [HubName],
poh.Reference1 as [ArhausOrderNumber],
orders.PartnerPrimaryOrderID [ProviderOrderNumber],
poh.ShipperName [Customer],
orders.DLName [Consignee],
Format(ScheduledFor.eventdate, 'MMM dd yyyy') + ' '+ FORMAT(ISNULL(ScheduledFor.OverrideWindowStart,ScheduledFor.StartTime), 'hh:mm tt') [TimeWindowStart],
Format(ScheduledFor.eventdate, 'MMM dd yyyy') + ' '+ FORMAT(ISNULL(ScheduledFor.OverrideWindowEnd,ScheduledFor.EndTime), 'hh:mm tt') [TimeWindowEnd], 
sl.ServiceLevel [Job],
pfi.sku [SKU],
pfi.Quantity [SKUQty],
pfi.Description [ItemName]


FROM dbo.tagnet_appointmentSPN_Orders Orders

JOIN tagnet_AppointmentSPN_PartnerFreightItems pfi
ON orders.PartnerPrimaryOrderID = pfi.PartnerPrimaryOrderID AND orders.partnerid = pfi.partnerid

INNER JOIN  dbo.tagnet_AppointmentSPN_PartnerOrderHeaders Poh
ON Poh.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID

LEFT JOIN tagnet_AppointmentSPN_ServiceProviders sps
ON sps.ServiceProviderID = orders.ServiceProviderID

LEFT JOIN (SELECT JobRecId, NewOrderStateId, Min(AuditDate) AD 
FROM tagnet.audit.SPNOrders
GROUP BY JobRecId, NewOrderStateId) sysad
ON sysad.JobRecId = Orders.JobRecID AND sysad.NewOrderStateId = Orders.OrderState

OUTER APPLY (SELECT TOP 1 DR.EventDate, jr.OverrideWindowStart, jr.OverrideWindowEnd, ew.StartTime, ew.EndTime
            FROM dbo.tagnet_AppointmentDispatchSPN_DailyResources dr, 
            tagnet_AppointmentDispatchSPN_EventWindows ew,
            dbo.tagnet_AppointmentDispatchSPN_Job2Resource jr
            JOIN dbo.tagnet_appointmentSPN_Orders Orders2 on Orders2.JobRecID = jr.JobRecID
            WHERE dr.ResourceID = jr.ResourceID
            AND orders2.JobRecID =jr.JobRecID
            AND ew.EventWindowID = dr.EventWindowID
            AND orders2.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
            AND orders2.jobtype = 'Delivery'
            ORDER BY DR.EventDate DESC
            ) ScheduledFor

outer apply (select top 1 o.servicelevel
from dbo.tagnet_appointmentSPN_Orders O
where o.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
and o.jobtype = 'Delivery') sl

WHERE

orders.JobType = 'Delivery'
AND orders.PartnerID = 453
AND orders.ServiceProviderID NOT IN (
    SELECT ServiceProviderID FROM tagnet_AppointmentSPN_ServiceProviders
    WHERE ISNULL(MasterSPCode, '' ) <> ''
)
AND EventDate > CAST(GETDATE() as date)
AND EventDate <= CAST(GETDATE()+1 as date)



  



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
#recipients = ['user_17a4fe@example.com', 'user_dc3ab7@example.com','user_8a9c12@example.com','user_20d835@example.com','user_47007c@example.com','user_aaf400@example.com', 'user_0aa22c@example.com']
#recipients = ['user_17a4fe@example.com', 'user_ace038@example.com', 'user_f374a7@example.com', 'user_130e50@example.com', 'user_36dd03@example.com', 'user_46bda4@example.com', 'user_8bdafe@example.com']
recipients = ['user_03287a@example.com', 'user_fd43d5@example.com']
#recipients = ['user_ace038@example.com']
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