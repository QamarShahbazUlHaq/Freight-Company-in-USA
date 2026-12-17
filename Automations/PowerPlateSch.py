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


summaryname = ('Power Plate Scheduled Report '+ date.today().strftime('%m/%d/%y'))
name = 'Power Plate Scheduled'
server = 'masked-server.example.local' 
database = 'tagnet' 
username = 'masked_user' 
password = '********'
sql = '''
 SELECT

orders.PartnerprimaryorderID [PRO #],
sps.SPPhysicalCity + ', ' + sps.SPPhysicalState [HubName],
poh.Reference2 as [Distribution Order],
poh.Reference1 as [Reference],
os.orderstatus as [OrderStatus],
cast(poh.DateAdded as date) as [Manifest/Registration Date],
cast(MAX(orders.DLActualArrive) as date) [Delivery Date],
orders.DLName [Consignee],
pfi.SerialNumber [Serial#],
pfi.sku [SKU],
sps.ServiceProviderID,
pfi.Description [Piece Name],
pfi.Quantity [Count],
[ScheduledFor].EventDate [Scheduled Date],
--n.notecode [Item Exception],
--items.note [Item Exception Reason]

STUFF((SELECT ', '+ n.NoteDescription
FROM dbo.tagnet_AppointmentSPN_OrderNotes notes
join dbo.tagnet_AppointmentSPN_OrderNoteCodes n
on n.NoteCode = notes.NoteCode
WHERE notes.partnerprimaryorderid = orders.partnerprimaryorderid
and notes.notecode in ('LS', 'DF', 'OS', 'CS', 'IC', 'PC', 'RC')
FOR xml PATH ('')), 1, 1, ''
) [Exceptions],

STUFF((SELECT ', '+ notes.Note
FROM dbo.tagnet_AppointmentSPN_OrderNotes notes
WHERE notes.partnerprimaryorderid = orders.partnerprimaryorderid
and notes.notecode in ('LS', 'DF', 'OS', 'CS', 'IC', 'PC', 'RC')
FOR xml PATH ('')), 1, 1, ''
) [Notes]

/*stuff((Select ', ' + item.notedescription
from dbo.tagnet_AppointmentSPN_OrderNoteCodes item,
dbo.tagnet_AppointmentSPN_OrderNotes n
where item.Notecode = n.Notecode
FOR xml PATH ('')), 1, 1, ''
) [Exception Description]*/

/*CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'AC') > 0 THEN 'T' ELSE 'F' END [Address Change],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'BP') > 0 THEN 'T' ELSE 'F' END [Bad Phone #],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'CC') > 0 THEN 'T' ELSE 'F' END [Customer Resheduled],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'CI') > 0 THEN 'T' ELSE 'F' END [COI Requested],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'CP') > 0 THEN 'T' ELSE 'F' END [Customer Picked Later Date],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'DA') > 0 THEN 'T' ELSE 'F' END [Delivery Attempted],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'DF') > 0 THEN 'T' ELSE 'F' END [Damaged Freight],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'DR') > 0 THEN 'T' ELSE 'F' END [Delay Recieving],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'DS') > 0 THEN 'T' ELSE 'F' END [Delivery Split],
--CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'NR') > 0 THEN 1 ELSE 0 END [NR],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'OH') > 0 THEN 'T' ELSE 'F' END [On Hold],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'OS') > 0 THEN 'T' ELSE 'F' END [Overage & Shortages],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'QP') > 0 THEN 'T' ELSE 'F' END [Quote Pending],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'RA') > 0 THEN 'T' ELSE 'F' END [Revisit Approval],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'SR') > 0 THEN 'T' ELSE 'F' END [SP Rescheduled Delivery],
--CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'SS') > 0 THEN 1 ELSE 0 END [SS],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'ST') > 0 THEN 'T' ELSE 'F' END [Extra Stair Approval Required],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'TB') > 0 THEN 'T' ELSE 'F' END [Truck Breakdown],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'TS') > 0 THEN 'T' ELSE 'F' END [Time Stop],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'UP') > 0 THEN 'T' ELSE 'F' END [Upgrade Required],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'WD') > 0 THEN 'T' ELSE 'F' END [Waiting on Disposition],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'WI') > 0 THEN 'T' ELSE 'F' END [Weather Issues],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'WS') > 0 THEN 'T' ELSE 'F' END [Wrong Service Partners],
--CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'IS') > 0 THEN 1 ELSE 0 END [IS],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'NC') > 0 THEN 'T' ELSE 'F' END [No Call/Show],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'MB') > 0 THEN 'T' ELSE 'F' END [Miltary Base],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'RH') > 0 THEN 'T' ELSE 'F' END [Reschedule],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'CR') > 0 THEN 'T' ELSE 'F' END [Consignee Refused],
CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'LS') > 0 THEN 'T' ELSE 'F' END [Lost Freight]*/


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




LEFT JOIN (SELECT JobRecId, NewOrderStateId, Min(AuditDate) AD 
FROM tagnet.audit.SPNOrders
GROUP BY JobRecId, NewOrderStateId) saudit
ON saudit.JobRecId = Orders.JobRecID AND sysad.NewOrderStateId = Orders.OrderState

outer apply(select top 1 o.OrderStatus
from dbo.tagnet_appointmentSPN_Orders O
where o.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
and o.jobtype = 'Delivery'
order by o.OrderStatus) os

/*outer apply (select top 1 notes.partnerprimaryorderID, notes.notecode
from dbo.tagnet_AppointmentSPN_OrderNotes notes
where notes.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
and notes.notecode in ()
order by notes.NoteCode desc) n

outer apply (select top 1 item.PartnerPrimaryOrderID, item.note
from dbo.tagnet_AppointmentSPN_OrderNotes item
where item.partnerprimaryorderID = orders.PartnerprimaryorderID
order by item.note asc)items*/
WHERE

orders.JobType = 'Delivery'
AND orders.PartnerID = 565
AND orders.ServiceProviderID NOT IN (
    SELECT ServiceProviderID FROM tagnet_AppointmentSPN_ServiceProviders
    WHERE ISNULL(MasterSPCode, '' ) <> ''
)
--AND cast(saudit.AD as date) = CAST(GETDATE()-1 as date)
--and orders.orderstate in (5, 9, 58, 66)
--and CAST(ScheduledFor.EventDate as date) >= cast(getdate()-10 as date)
and os.orderstatus = 'Delivery Date Scheduled'
group by
sps.SPPhysicalCity,
sps.SPPhysicalState,
sps.ServiceProviderID,
os.orderstatus,
poh.Reference1,
poh.Reference2,
orders.DLName,
pfi.SerialNumber,
pfi.sku,
pfi.Description,
pfi.Quantity,
[ScheduledFor].EventDate,
poh.DateAdded,
--n.NoteCode,
--items.Note,
orders.PartnerPrimaryOrderID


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
recipients = ['user_a70ae6@example.com', 'user_d246a3@example.com', 'user_f8c5e6@example.com', 'user_72fe33@example.com',  'user_9263a0@example.com' , 'user_cc76cf@example.com' , 'user_f738a2@example.com', 'user_a90197@example.com', 'user_f374a7@example.com']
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