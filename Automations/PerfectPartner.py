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

server = 'masked-server.example.local' 
database = 'tagnet' 
username2 = 'masked_user' 
password2 = '********'

sql = '''DECLARE @ServiceProviderID varchar(5) = NULL;

WITH PerfectPartner (OrderStatus, FinalMile, ShipperName, PRO#, ServiceProviderID, ConsigneeName, [Last Scan], OrderState, JobType)
AS  
(

SELECT DISTINCT
--CONCAT(
'Load Required'--,om1.MovementItem) as OrderStatus
,delivery.ServiceProviderID as FinalMile
,poh.ShipperName  
,tao.PartnerPrimaryOrderID as PRO#
,om1.MovementFacilityId as ServiceProviderID
,delivery.DLName as ConsigneeName
,om1.MovementDate as [Last Scan]
, 99 as OrderState
-- , DATEDIFF(d, om1.MovementDate, GETDATE()) as NumberOfDays
,'LINEHAUL' as JobType  
FROM
tagnet_AppointmentSPN_OrderMovementEvents om1
LEFT JOIN tagnet_AppointmentSPN_OrderMovementEvents om2 on
-- om1.MovementFacilityId <> om2.MovementFacilityId
--AND
om1.MovementItem = om2.MovementItem
AND om2.MovementDate > om1.MovementDate
AND om2.MovementCode IN ('SetOnboardScan', 'SetTruckload', 'SetTruckUnload')
INNER JOIN tagnet_AppointmentSPN_Orders tao on tao.JobRecID = om1.JobRecID
INNER JOIN tagnet_AppointmentSPN_PartnerOrderHeaders poh on poh.PartnerPrimaryOrderID = tao.PartnerPrimaryOrderID
INNER JOIN tagnet_AppointmentSPN_Orders delivery on delivery.PartnerPrimaryOrderID = tao.PartnerPrimaryOrderID
    AND delivery.JobType = 'DELIVERY'
    AND delivery.OrderState NOT IN (5, 10, 50, 16, 13, 60, 44)
    AND ( (delivery.ServiceProviderID <> @ServiceProviderID or @ServiceProviderID IS NULL)  OR delivery.ServiceProviderID <> om2.MovementFacilityId)
LEFT JOIN tagnet_AppointmentSPN_OrderNotes ton on ton.PartnerPrimaryOrderID = tao.PartnerPrimaryOrderID
    AND ton.NoteCode IN ('RE', 'DF', 'HF')

--   CROSS APPLY(SELECT TOP 1
--                 ome.MovementDate, ome.MovementCode
--             FROM [tagnet_AppointmentSPN_OrderMovementEvents] ome
--             WHERE ome.JobRecID  IN (SELECT JobRecID FROM tagnet_AppointmentSPN_Orders WHERE PartnerPrimaryOrderID = poh.PartnerPrimaryOrderID)
           
--             ORDER BY ome.MovementDate DESC) lastscan
WHERE (om1.MovementFacilityId = @ServiceProviderID OR @ServiceProviderID IS NULL)
-- and lastscan.MovementCode IN ('SetTruckLoad', 'SetTruckUnload', 'SetOnboardScan')
AND om2.JobRecID IS NULL
AND om1.MovementDate < DATEADD(d, -8, GETDATE())
AND ton.noteID IS NULL
AND tao.JobType = 'LINEHAUL'
AND om1.MovementCode IN ('SetOnboardScan', 'SetTruckUnload')
AND tao.PartnerID NOT IN (3, 999, 9263)
AND poh.BillingControlNumber IS NULL
AND ISNULL(delivery.BillingStatusCode, '') = ''
UNION
        SELECT
            CASE WHEN oif.EventResourceDate IS NOT NULL AND StateID = 88 THEN (state.StateName + ' Scheduled ')   ELSE state.StateName END as OrderStatus
        , oif.ServiceProviderID as FinalMile    
      , poh.ShipperName
      , oif.[PartnerPrimaryOrderID] as PRO#
      , (CASE WHEN OrderState = 87 AND JobType = 'DELIVERY' THEN ServiceProviderID
     
      WHEN OrderState = 87 AND JobType <> 'DELIVERY' THEN LEFT(DLName, 5)
        WHEN @ServiceProviderID IS NOT NULL THEN @ServiceProviderID
      ELSE [ServiceProviderID] END ) as ServiceProviderID
     
      , [DLName] as ConsigneeName
      ,lastscan.MovementDate as [Last Scan]
      , OrderState    
    -- , DATEDIFF(d, oif.LastStateChange, GETDATE()) as NumberOfDays
    , oif.JobType as JobType
        FROM [tagnet].[dbo].[tagnet_AppointmentDispatchSPN_OrderInfo] oif
            INNER JOIN tagnet_AppointmentSPN_Partners par on par.PartnerID = oif.PartnerID
            INNER JOIN tagnet_AppointmentSPN_PartnerOrderHeaders poh on poh.PartnerPrimaryOrderID  = oif.PartnerPrimaryOrderID
            INNER JOIN tagnet_AppointmentSPN_OrderStates state on state.StateID = oif.OrderState
  OUTER APPLY(SELECT TOP 1
                ome.MovementDate
            FROM [tagnet_AppointmentSPN_OrderMovementEvents] ome
            WHERE ome.JobRecID  IN (SELECT JobRecID FROM tagnet_AppointmentSPN_Orders WHERE PartnerPrimaryOrderID = poh.PartnerPrimaryOrderID)
            and ome.MovementCode IN ('SetTruckLoad', 'SetTruckUnload', 'SetOnboardScan')
            ORDER BY ome.MovementDate DESC) lastscan
        WHERE OrderState IN (36, 54, 51, 11, 80, 53, 86, 87, 91, 88, 101, 111)
            AND (
                (oif.JobType IN ('LINEHAUL') AND (@ServiceProviderID IS NULL OR LEFT(PUName, 5) = @ServiceProviderID))
            OR (oif.JobType IN ('Pickup', 'Delivery') AND (ServiceProviderID = @ServiceProviderID OR @ServiceProviderID IS NULL) )
            OR (oif.JobType IN ('VENDOR_PICKUP') AND (@ServiceProviderID IS NULL OR LEFT(DLName, 5) = @ServiceProviderID))
                )
 )
SELECT ServiceProviderID,
COUNT(Orderstatus) [Total],
SUM(CASE WHEN Orderstatus = 'Load Required' THEN 1 ELSE 0 END) [Load Required],
SUM(CASE WHEN Orderstatus = 'Deluxing Required' THEN 1 ELSE 0 END) [Deluxing Required],
SUM(CASE WHEN Orderstatus = 'Escalated Delivery Issues' THEN 1 ELSE 0 END) [Escalated Delivery Issues],
SUM(CASE WHEN Orderstatus = 'Onboard Required' THEN 1 ELSE 0 END) [Onboard Required],
SUM(CASE WHEN Orderstatus = 'Onboard Required w BOL' THEN 1 ELSE 0 END) [Onboard Required w BOL],
SUM(CASE WHEN Orderstatus = 'Overage & Shortage' THEN 1 ELSE 0 END) [Overage & Shortage],
SUM(CASE WHEN Orderstatus = 'Photos Needed' THEN 1 ELSE 0 END) [Photos Needed],
SUM(CASE WHEN Orderstatus = 'Photos Needed - Packaged Return' THEN 1 ELSE 0 END) [Photos Needed - Packaged Return],
SUM(CASE WHEN Orderstatus = 'PODS Needed' THEN 1 ELSE 0 END) [PODS Needed],
SUM(CASE WHEN Orderstatus = 'Resources Needed' THEN 1 ELSE 0 END) [Resources Needed],
SUM(CASE WHEN Orderstatus = 'Returns Needing Onboard' THEN 1 ELSE 0 END) [Returns Needing Onboard],
SUM(CASE WHEN Orderstatus = 'Unload Required' THEN 1 ELSE 0 END) [Unload Required],
SUM(CASE WHEN Orderstatus = 'Unload Required Scheduled' THEN 1 ELSE 0 END) [Unload Required Scheduled],
SUM(CASE WHEN Orderstatus = 'Dock Search' THEN 1 ELSE 0 END) [Dock Search],
SUM(CASE WHEN Orderstatus not in ('Load Required','Dock Search', 'Deluxing Required', 'Escalated Delivery Issues','Onboard Required','Onboard Required w BOL', 'Overage & Shortage', 'Photos Needed', 'Photos Needed - Packaged Return', 'PODS Needed', 'Resources Needed','Returns Needing Onboard', 'Unload Required', 'Unload Required Scheduled') THEN 1 ELSE 0 END) [Other]


FROM PerfectPartner

where serviceproviderID is not null and ServiceProviderID !='' and ServiceProviderID !=' ' and ServiceProviderID !='ASN'
GROUP BY ServiceProviderID
'''

# SQL Variables
##fromdate = date.today() - timedelta(30)
#todate =  date.today()
sqlprocedure = "tagnet_Parker_SPNCustomerInvoiceDetails4"
#sqlparams = custid #[custid, fromdate, todate]

filename = 'WorkbookData'

# Files
csvfile = 'E:\\Python code\\files\\'+sqlprocedure+'.csv'
excelfile = 'E:\\Python code\\files\\'+sqlprocedure+'.xlsx'
#Date Variables 
today = date.today()
#yesterday = today - timedelta(days=1)
#eightdaysago = yesterday - timedelta(days=6)


# Email Info
smtp = 'smtp-relay.example.com'
port = 25
fromaddr = 'user_6d686e@example.com'
recipients = ['user_17a4fe@example.com', 'user_17a4fe@example.com']
subject = "Perfect Partner"
body = "Hello,\n\n Attached is the data"
attachmentname = subject+'.xlsx'




class TagnetData:
	def __init__(self, server, database, username, password, sql):
		self.server = server
		self.database = database
		self.username = username
		self.password = password
		#self.sqlprocedure = sqlprocedure
		#self.params = params
		self.sql = sql 

	def StoredProcedure2Csv(self):
		cnxn = pyodbc.connect('DRIVER={ODBC Driver 17 for SQL Server};SERVER=' +
			self.server + ';DATABASE=' + self.database + ';UID=' + self.username + ';PWD=' + self.password)
		cursor = cnxn.cursor()
		cursor.execute(self.sql) 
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

		tabname = 'data'



		df = pd.read_csv(csvfile, encoding='utf-8')
		df.to_excel(writer, sheet_name=tabname, index=False, header=False, startrow=1)

		#Excel Formatting
		worksheet = writer.sheets[tabname]
		for col_num, value in enumerate(df.columns.values):
			worksheet.write(0, col_num, value, format3)
		worksheet.set_column('A:S', 14)
		worksheet.set_column('U:AA', 12.5, format5)
		#worksheet.set_column('V:X', 12.5)
		worksheet.freeze_panes(1, 0)

		writer.save()

def Main():
	x = TagnetData(server, database, username2, password2, sql)
	x.StoredProcedure2Csv()

	y = XlsxWriter(csvfile, excelfile)
	y.Excel()

	z = Email(smtp, port, fromaddr , recipients , subject , body , attachmentname)
	z.Email_data()

Main()