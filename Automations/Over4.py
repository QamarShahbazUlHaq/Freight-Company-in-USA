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


summaryname = ('New Touches Over Four Report ')
name = ('Summary' )
server = 'masked-server.example.local' 
database = 'tagnet' 
username = 'masked_user' 
password = '********'
sql = '''
 

WITH Scans (PartnerprimaryorderID, MovementFacilityId, [day], seqnum, seqnum_v)
AS
(
select ord.PartnerprimaryorderID, MovementFacilityId, Cast(movementdate as date) [day],
row_number() over (partition by ord.PartnerprimaryorderID order by Cast(movementdate as date)) as seqnum,
row_number() over (partition by ord.PartnerprimaryorderID, MovementFacilityId order by Cast(movementdate as date)) as seqnum_v
from dbo.tagnet_AppointmentSPN_OrderMovementEvents ome1
left join dbo.tagnet_AppointmentSPN_Orders as ord
on ome1.JobRecID = ord.JobRecID
where --ord.PartnerPrimaryOrderID = '40U155742' and -- 40U155742 255U337857
ome1.MovementCode = 'SetTruckLoad'
GROUP BY  ord.PartnerprimaryorderID, MovementFacilityId, Cast(movementdate as date)
)

/*SELECT *,
dense_rank() over (partition by PartnerprimaryorderID order by (seqnum - seqnum_v), MovementFacilityId) as grp,
row_number() over (partition by PartnerprimaryorderID, (seqnum - seqnum_v), MovementFacilityId order by [day]) as grp_seqnum

FROM Scans
order by seqnum*/



select
orders.partnerprimaryorderID as ProNum,
ome2.LastScan,
cnt.number

from dbo.tagnet_AppointmentSPN_Orders as orders
LEFT JOIN (SELECT Scans1.partnerprimaryorderID, COUNT(Scans1.[day]) number
FROM (
    SELECT *,
    dense_rank() over (partition by PartnerprimaryorderID order by (seqnum - seqnum_v), MovementFacilityId) as grp,
    row_number() over (partition by PartnerprimaryorderID, (seqnum - seqnum_v), MovementFacilityId order by [day]) as grp_seqnum
    FROM Scans) Scans1

WHERE grp_seqnum < 2

GROUP BY Scans1.partnerprimaryorderID
) cnt ON cnt.partnerprimaryorderID = orders.PartnerPrimaryOrderID

outer apply (select ord.PartnerprimaryorderID, max(MovementDate) as LastScan
from dbo.tagnet_AppointmentSPN_OrderMovementEvents ome2
join dbo.tagnet_AppointmentSPN_Orders as ord
on ome2.JobRecID = ord.JobRecID
where ord.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
and ome2.MovementCode = 'SetTruckLoad'
group by ord.PartnerPrimaryOrderID
) ome2

where
--orders.PartnerPrimaryOrderID = '255U337857'and 
ome2.LastScan >= CAST(getdate()-1 as DATE)
and ome2.LastScan < CAST(getdate() as DATE)
and cnt.number = 4

group by
orders.PartnerPrimaryOrderID,
ome2.LastScan,
cnt.number


  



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
recipients = ['user_17a4fe@example.com', 'user_17a4fe@example.com', 'user_70530b@example.com' ]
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