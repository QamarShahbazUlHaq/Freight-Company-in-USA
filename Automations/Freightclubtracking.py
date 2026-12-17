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
tagserver = 'masked-server.example.local' 
tagdatabase = 'tagnet' 
tagusername = 'masked_user' 
tagpassword = '********'
# SQL Variables
custid = (
'30007', '30070')
#fromdate = date.today() - timedelta(30)
#todate =  date.today()
sqlprocedure = "tagnet_Parker_SPNCustomerInvoiceDetails4"
sqlparams  =custid #[custid, fromdate, todate]
sql = '''
SELECT

c.PartnerPrimaryOrderID [Tracking #],
poh.Reference1 [Freight Club ID],
poh.Reference2 [Customer PO],
--isnull(masp.MasterPartnerName, partner.PartnerName) as [Customer],
poh.DateAdded [Booked Date],
max(vp.PURequireWindowStart) AS [Scheduled Pickup],
min(vp.PUActualArrive) [PickupDate],
onbscan.onb [OnboardScan],
eta.arrivaldateb [ETA to Destination Terminal],
--scan.onboardscandate,
--orde.ServiceProviderID as [FC],
--a.EventDate AS [Scheduled Date],
sch.scheduleddate [Scheduled Appointment Date],
lastscan.movementdate [Last Scan Date],
lastscan.MovementFacilityId [Last Scan Location],

--scan.lastscandate,
--scan.lastscanlocation,

(CASE 
    WHEN c.OrderState IN (14,10,22,13,82,23,53,32,50,19,83,72,44,84,45,46,47,55,48,4) THEN 'Email customer care'
    WHEN c.OrderState IN (17,60, 12) THEN c.OrderStatus
    WHEN c.OrderState IN (68,16,70,79) THEN 'Claim issues'
    WHEN c.OrderState IN (9,5,7,20,54,73) THEN 'Delivery and approved'
    WHEN c.OrderState IN (26) THEN 'Delivery attempted'
    WHEN c.OrderState IN (1) THEN
        (CASE 
            WHEN onbscan.onb IS NULL
                THEN 'Order Acknowledged'
                ELSE 'Linehaul Transit'
        END)
    WHEN c.OrderState IN (49,92,18,91,51,67,57,64,43,58,42,66,11,81,80,28,27,86,63,6,8,88) THEN 'Linehaul Transit'
    WHEN c.OrderState IN (62) THEN 'N/A'
    --WHEN orders.OrderState IN (40) THEN 'foo' /Only show whats on delivery leg/
    WHEN c.OrderState IN (37) THEN 'Ready for Pickup at Vendor'
    WHEN c.OrderState IN (85,61,2,24,15,36,120) THEN 'Ready to schedule'
    WHEN c.OrderState IN (3,34,35,33) THEN 'Scheduled for delivery'
    WHEN c.OrderState IN (39,71) THEN 'Vendor pickup is confirmed'
    WHEN c.OrderState IN (38,87,41) THEN 'Vendor pickup is scheduled'
        ELSE 'Linehaul Transit' END) as Status



/*(SELECT Zone
FROM dbo.tagnet_Geo_Zipcode2Zone AS GeoZ
WHERE GeoZ.Destination_Zipcode = c.DLZipcode
AND GeoZ.Origin_Zipcode = c.PUZipcode
AND GeoZ.PartnerID = '2') [Zone]*/

FROM  [dbo].[tagnet_AppointmentSPN_Orders] c

-- outer apply (select top 1 serviceproviderID
-- from dbo.tagnet_AppointmentSPN_Orders as fc
-- where fc.partnerprimaryorderID = c.PartnerPrimaryOrderID
-- and jobtype = 'Delivery'
-- AND fc.ServiceProviderID NOT IN (
--     SELECT ServiceProviderID FROM tagnet_AppointmentSPN_ServiceProviders
--     WHERE ISNULL(MasterSPCode, '' ) <> ''
-- ) ) orde

LEFT JOIN(SELECT PartnerPrimaryOrderID, puzipcode, dlactualarrive, PUActualArrive, purequirewindowstart
FROM dbo.tagnet_appointmentSPN_Orders
WHERE jobtype in ('vendor_pickup', 'pickup')
AND OrderState NOT IN (10,50,82)) vp
ON vp.PartnerPrimaryOrderID = c.PartnerPrimaryOrderID


left join dbo.tagnet_AppointmentSPN_partnerid2masterpartner as masp
on masp.PartnerID = c.PartnerID

left join dbo.tagnet_AppointmentSPN_Partners as partner
on partner.PartnerID = c.PartnerID

INNER JOIN  dbo.tagnet_AppointmentSPN_PartnerOrderHeaders Poh
ON Poh.PartnerPrimaryOrderID = c.PartnerPrimaryOrderID

LEFT JOIN (SELECT partnerprimaryorderid,AddressType, Name, City, State, Zipcode
FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints
WHERE Addresstype = 'UL') as UL
ON c.PartnerPrimaryOrderID = UL.PartnerPrimaryOrderID

outer apply(SELECT TOP 1 ome.MovementCode, ome.MovementFacilityId, ome.movementdate
        FROM dbo.tagnet_AppointmentSPN_OrderMovementEvents ome
        JOIN dbo.tagnet_appointmentSPN_Orders ord ON ome.JobRecID = ord.JobRecID
        WHERE ord.partnerprimaryorderid =  c.partnerprimaryorderid
        AND MovementFacilityId NOT IN('ASN', 'NC012', 'IL012', 'WA029', 'DDDC', 'WDDC', 'WCDC', 'ACKTX', 'CA043', 'CO007','LVSAC','NC011', 'NJ008', 'SCDCH', 'SCDCO','SCDDP','SCDDV','SCDPT')
       -- AND ome.MovementDate > @Cutoff
        AND ome.movementcode IN ('SetOnboardScan','SetTruckLoad','SetTruckUnload', 'OutForDelivery','DELIVERED')
        AND ome.movementdate = (SELECT MAX(ome2.movementdate)
                FROM dbo.tagnet_AppointmentSPN_OrderMovementEvents ome2
                JOIN dbo.tagnet_appointmentSPN_Orders ord2 ON ome2.JobRecID = ord2.JobRecID
                WHERE ord2.PartnerPrimaryOrderID = c.partnerprimaryorderid
                AND ome2.movementcode IN ('SetOnboardScan','SetTruckLoad','SetTruckUnload', 'OutForDelivery','DELIVERED')
             --   AND ome2.MovementDate > @Cutoff
                )
) lastscan

outer apply (SELECT b.PartnerPrimaryOrderID, MIN(a.MovementDate) onb 
FROM dbo.tagnet_AppointmentSPN_OrderMovementEvents a
INNER JOIN dbo.tagnet_appointmentSPN_Orders b ON b.jobrecid = a.JobRecID
WHERE a.movementcode IN ('SetOnboardScan','SetTruckLoad','SetTruckUnload')
and b.PartnerPrimaryOrderID = c.PartnerPrimaryOrderID
and MovementFacilityId NOT IN('ASN', 'NC012', 'IL012', 'WA029', 'DDDC', 'WDDC', 'WCDC', 'ACKTX', 'CA043', 'CO007','LVSAC','NC011', 'NJ008', 'SCDCH', 'SCDCO','SCDDP','SCDDV','SCDPT')
GROUP BY b.PartnerPrimaryOrderID) onbscan


outer apply (SELECT MAX(DR.EventDate) as ScheduledDate
FROM dbo.tagnet_AppointmentDispatchSPN_DailyResources dr, 
dbo.tagnet_AppointmentDispatchSPN_Job2Resource jr,
dbo.tagnet_AppointmentSPN_Orders o
WHERE dr.ResourceID = jr.ResourceID
AND o.JobRecID =jr.JobRecID
and o.PartnerPrimaryOrderID = c.PartnerPrimaryOrderID
group by o.PartnerPrimaryOrderID


) sch
	-- outer apply(select  sc.LastScanLocation, sc.lastscandate, sc.onboardscandate, sc.PartnerPrimaryOrderID
	-- from [LV-REPORTING].[tagnet_reporting].[dbo].[analysis_registeredorders] as sc
	-- where sc.PartnerPrimaryOrderID = c.PartnerPrimaryOrderID) Scan

OUTER APPLY (SELECT TOP 1 eta.ArrivalDateB
            FROM [dbo].[tagnet_AppointmentSPN_ETA] eta
            LEFT JOIN tagnet_AppointmentSPN_LoadTracking lt on lt.LoadID = eta.LoadID
            WHERE  eta.PartnerPrimaryOrderID = c.PartnerPrimaryOrderID
            AND eta.createdat = (SELECT MAX(b.createdat)
                                FROM [dbo].[tagnet_AppointmentSPN_ETA] b
                                where eta.PartnerPrimaryOrderID = b.PartnerPrimaryOrderID
                                )) eta


WHERE --cast(a.[EventDate] as date) >= cast(GETDATE() as date)
  c.JobType in ('DELIVERY', 'Pickup')
--AND c.partnerID = '2'
--AND A.EVENTDATE > GETDATE()-365
--AND c.OrderState NOT IN (10,50,82)
AND c.PartnerID NOT IN (3,999,99,9263)
--and c.DLActualArrive is null
AND partner.COPSBillingCustomer IN (
'30007', '30070')
and c.OrderState NOT IN (5, 10, 50, 9, 7, 26, 82, 73, 13, 26, 54, 16)
AND
 ISNULL(c.BillingStatusCode, '') = ''
 and (onbscan.onb is not NULL or ( poh.dateadded >= getdate()-60 and onbscan.onb is null) )


GROUP BY 
c.JobControlNumber,
--a.EventDate,
c.partnerID,
--orde.ServiceProviderID,
c.PartnerPrimaryOrderID,
c.DLActualArrive,
 masp.MasterPartnerName
 ,partner.PartnerName,
poh.Reference1,
poh.Reference2,
c.jobrecID,
poh.DateAdded,
--scan.lastscandate,
--scan.lastscanlocation,
--scan.onboardscandate,
c.orderstate,
c.orderstatus,
vp.partnerprimaryorderID,
lastscan.movementdate,
lastscan.MovementFacilityId,
sch.ScheduledDate,
eta.arrivaldateb,
onbscan.onb
--vp.PURequireWindowStart


'''

# Files
csvfile = 'E:\\Python code\\files\\'+sqlprocedure+'.csv'
excelfile = 'E:\\Python code\\files\\'+sqlprocedure+'.xlsx'
#Date Variables 
today = date.today()
yesterday = today - timedelta(days=1)
#eightdaysago = yesterday - timedelta(days=6)

# Email Info
smtp = 'smtp-relay.example.com'
port = 25
fromaddr = 'user_6d686e@example.com'
recipients = ['user_8b05c5@example.com', 'user_17a4fe@example.com']
subject = "Freight Club Tracking Report " + yesterday.strftime('%m/%d/%y')
tabname = "Orders"
body = "Hello,\n\n Attached is the file.\n\n Thank you!"
attachmentname = subject+'.xlsx'

class TagnetData:
	def __init__(self, server, database, username, password, sqlprocedure,params):
		self.server = server
		self.database = database
		self.username = username
		self.password = password
		self.sqlprocedure = sqlprocedure
		self.params = params

	def StoredProcedure2Csv(self):
		cnxn = pyodbc.connect('DRIVER={ODBC Driver 17 for SQL Server};SERVER=' +
			self.server + ';DATABASE=' + self.database + ';UID=' + self.username + ';PWD=' + self.password)
		cursor = cnxn.cursor()
		cursor.execute(sql) 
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

		df = pd.read_csv(csvfile, encoding='utf-8')
		df.to_excel(writer, sheet_name=tabname, index=False, header=False, startrow=1)

		#Excel Formatting
		worksheet = writer.sheets[tabname]
		for col_num, value in enumerate(df.columns.values):
			worksheet.write(0, col_num, value, format3)
		worksheet.set_column('A:S', 14)
		worksheet.set_column('U:AA', 12.5, format5)
		#worksheet.set_column('V:X', 12.5)


		writer.save()

def Main():
	x = TagnetData(tagserver, tagdatabase, tagusername, tagpassword, sqlprocedure , sqlparams)
	x.StoredProcedure2Csv()

	y = XlsxWriter(csvfile, excelfile)
	y.Excel()

	z = Email(smtp, port, fromaddr , recipients , subject , body , attachmentname)
	z.Email_data()

Main()