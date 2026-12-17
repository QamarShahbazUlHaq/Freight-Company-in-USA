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

sql = '''DECLARE
  --  @startDate DATETIME,
--	@endDate DATETIME,
	@PartnerID int = NULL

--SET @startDate = '2022-03-01'
--SET @endDate = '2022-03-31'
--SET @PartnerID = '40'*/

SELECT
CASE
WHEN partners.PartnerID = '263' AND (SELECT COUNT(o.ServiceLevel)
FROM dbo.tagnet_AppointmentSPN_orders O
WHERE O.ServiceLevel = 'WG Install'
and O.PartnerPrimaryOrderID = ord.PartnerPrimaryOrderID
and O.JobType = 'delivery'
AND PartnerID ='263') > 0
THEN 'AAFES-Appliance'

WHEN partners.PartnerID = '263' AND COUNT(ld.ServiceProviderID) > 0
THEN 'AAFES-FM'

WHEN partners.PartnerID = '263'
THEN 'AAFES-LH'

WHEN partners.PartnerID = '40' AND SUM(ord.CustomerInvoiceAmount) < 100
THEN 'Abbyson-MISC Charges'

ELSE partners.PartnerName
END[Customer],

poh.ShipperName,
ord.PartnerPrimaryOrderID,
poh.DateAdded,
MAX(ConfirmedDL.DLActualArrive) as [Delivered],
poh.BillingSubmissionDate,
LastDL.OrderStatus,
ld.City [LD_City],
ld.state [LD_State],
ld.Zipcode [LD_Zip],

STUFF((SELECT ', '+ ord2.ServiceProviderID
FROM dbo.tagnet_AppointmentSPN_orders ord2
WHERE ord2.partnerprimaryorderid = ord.partnerprimaryorderid
AND jobtype in ('PickUp', 'Vendor_Pickup')
AND OrderState NOT IN(10,50,82)
GROUP BY ord2.partnerprimaryorderid, ord2.ServiceProviderID
FOR xml PATH ('')), 1, 1, '') [Pickup FC],

(SELECT top 1 Zone
FROM dbo.tagnet_Geo_Zipcode2Zone AS GeoZ,
dbo.tagnet_AppointmentSPN_Orders ld2
WHERE GeoZ.Destination_Zipcode = ld2.PUZipcode
AND GeoZ.Origin_Zipcode = ld2.DLZipcode
and ld2.PartnerPrimaryOrderID = ord.PartnerPrimaryOrderID
and ld2.JobType in ('Pickup', 'Vendor_pickup')
and zone is not null
AND GeoZ.PartnerID = '2') [Pickup Zone],

ul.City [UL_City],
ul.state [UL_State],
ul.Zipcode [UL_Zip],

STUFF((SELECT ', '+ ord2.ServiceLevel
FROM dbo.tagnet_AppointmentSPN_orders ord2
WHERE ord2.partnerprimaryorderid = ord.partnerprimaryorderid
AND jobtype = 'delivery'
AND OrderState NOT IN(10,50,82)
GROUP BY ord2.partnerprimaryorderid, ord2.ServiceLevel
FOR xml PATH ('')), 1, 1, '') ServiceLevels,

STUFF((SELECT ', '+ ord2.ServiceProviderID
FROM dbo.tagnet_AppointmentSPN_orders ord2
WHERE ord2.partnerprimaryorderid = ord.partnerprimaryorderid
AND jobtype = 'delivery'
AND OrderState NOT IN(10,50,82)
GROUP BY ord2.partnerprimaryorderid, ord2.ServiceProviderID
FOR xml PATH ('')), 1, 1, '') [Delivery FC],



geoZ.Zone as [Delivery Zone],
pfi.ONBPieces,
LastDL.totalweight [Dim Weight],
pfi.Wgt [ActualWeight],
pfi.QBFT [Cube],
ISNULL(SUM(ord.CustomerInvoiceAmount),0) [Revenue],
ISNULL(SUM(ServicePartnerPayTotal),0) [Expense],
ISNULL((SUM(ord.CustomerInvoiceAmount) - SUM(ServicePartnerPayTotal))/COUNT(DISTINCT ord.PartnerPrimaryOrderID),0) [Unit Profit],
ISNULL(SUM(del.delcost),0) [Delivery],
ISNULL(SUM(lh.lhcost),0) [Line Haul],
ISNULL(SUM(vp.vpcost),0) [Vendor Pickup],
ISNULL(SUM(rp.rpcost),0) [Resi Pickup],
ISNULL(SUM(cr.crcost),0) [Crossdock],
ISNULL(SUM(bl.blcost),0) [Billing/Other],
COUNT(lh.JobRecID) [lhlegs],

CASE WHEN COUNT(ld.ServiceProviderID) > 0
THEN 'TRUE'
ELSE 'FALSE'
END AS [Final Mile?],

CASE WHEN COUNT(fa.JobRecID) > 0
THEN 'TRUE'
ELSE 'FALSE'
END AS [Free Astray?],

--ISNULL(SUM(spc.spccost),0) [Special Pay],

sum(case when ((spc.spccost) > 0)
--FROM tagnet_AppointmentSPN_OrderAccessorials spc
--and spc.spccost = 'Special Pay'
and jobtype = 'Delivery'
then spc.spccost
else 0 end) as [Special Pay Delivery],

sum(case when ((spc.spccost) > 0)
--FROM tagnet_AppointmentSPN_OrderAccessorials spc
--and spc.spccost = 'Special Pay'
and jobtype != 'Delivery'
then spc.spccost
else 0 end) as [Special Pay Pick Up],

(SELECT COUNT(ordn.NoteCode) SS
FROM dbo.tagnet_appointmentSPN_OrderNotes ordn
WHERE ordn.notecode = 'SS'
AND ord.PartnerPrimaryOrderID = ordn.PartnerPrimaryOrderID) [Split],

--vp.serviceproviderID as [FCID],
ISNULL(SUM(ord.RevenueBaseRate),0) [Base_Rev],
ISNULL(SUM(ord.RevenueBeyond),0) [Bey_Rev],
ISNULL(SUM(ord.RevenueAddOns),0) [Addon_Rev],
ISNULL(SUM(ord.RevenueTechnology),0) [Tech_Rev],
ISNULL(SUM(ord.RevenueFSC),0) [FSC_Rev],
ISNULL(SUM(oa2.TS_Rev),0) TS_Rev,
ISNULL(SUM(oa2.TS_Cost),0) TS_Cost,
ISNULL(SUM(oa2.Atpmt_Rev),0) Atpmt_Rev,
ISNULL(SUM(oa2.Atpmt_Cost),0) Atpmt_Cost,
ISNULL(SUM(oa2.INS_Rev),0) INS_Rev,
ISNULL(SUM(oa2.INS_Cost),0) INS_Cost,
ISNULL(SUM(oa2.PCK_Rev),0) PCK_Rev,
ISNULL(SUM(oa2.PCK_Cost),0) PCK_Cost,
ISNULL(SUM(oa2.Disp_Rev),0) Disp_Rev,
ISNULL(SUM(oa2.Disp_Cost),0) Disp_Cost,
ISNULL(SUM(oa2.Othr_Rev),0) Othr_Rev,
ISNULL(SUM(oa2.Othr_Cost),0) Othr_Cost

FROM dbo.tagnet_appointmentspn_orders ord

INNER JOIN dbo.tagnet_appointmentSPN_PartnerOrderHeaders poh
ON ord.partnerprimaryorderid = poh.PartnerPrimaryOrderID

INNER JOIN dbo.tagnet_appointmentSPN_Partners partners
ON partners.PartnerID = ord.PartnerID

OUTER APPLY (SELECT TOP 1 a.PartnerPrimaryOrderID, a.DLActualArrive
FROM dbo.tagnet_appointmentSPN_Orders a
WHERE a.Jobtype = 'delivery'
AND ord.PartnerPrimaryOrderID = a.PartnerPrimaryOrderID
AND a.Orderstatus IN('Delivered and Approved', 'Confirmed Returned', 'Confirmed Destroyed',
'Original Returned', 'Disposal Resolved', 'Claims Resolved')
ORDER BY a.DLActualArrive DESC) ConfirmedDL

OUTER APPLY (SELECT TOP 1 a.PartnerPrimaryOrderID, a.ServiceLevel, a.OrderStatus, a.totalweight, DLZipcode, PUZipcode, PartnerID
FROM dbo.tagnet_appointmentSPN_Orders a
WHERE a.Jobtype = 'delivery'
AND ord.PartnerPrimaryOrderID = a.PartnerPrimaryOrderID
ORDER BY a.DLActualArrive DESC) LastDL

OUTER APPLY (SELECT TOP 1  origin.partnerprimaryorderid, origin.AddressType, origin.Name, origin.City, origin.State, origin.Zipcode, spn.ServiceProviderID
FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints origin
LEFT JOIN tagnet_AppointmentSPN_ServiceProviders spn on spn.ServiceProviderID = LEFT(origin.Name, 5)
WHERE Addresstype = 'LD'
AND Ord.PartnerPrimaryOrderID = origin.PartnerPrimaryOrderID
) LD

OUTER APPLY (SELECT TOP 1  PartnerPrimaryOrderID, city, state, zipcode
FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints origin
WHERE Addresstype = 'UL'
AND Ord.PartnerPrimaryOrderID = origin.PartnerPrimaryOrderID
) UL

LEFT JOIN (SELECT Zone, Destination_Zipcode, Origin_Zipcode, PartnerID
FROM dbo.tagnet_Geo_Zipcode2Zone) GeoZ
ON Geoz.Destination_Zipcode = LastDL.DLZipcode
AND GeoZ.Origin_Zipcode = LastDL.PUZipcode
AND GeoZ.PartnerID = LastDL.PartnerID

LEFT JOIN (SELECT partnerprimaryorderid, SUM(quantityonboarded) ONBPieces, SUM(weight) Wgt, SUM(QBft) QBFT
FROM tagnet_AppointmentSPN_PartnerFreightItems
GROUP BY partnerprimaryorderid) pfi
ON pfi.partnerprimaryorderid = ord.PartnerPrimaryOrderID

LEFT JOIN(SELECT JobRecID, SUM(ServicePartnerPayTotal) delcost
FROM dbo.tagnet_appointmentspn_orders
WHERE JobType = 'Delivery'
AND BillingStatusCode ='I'
AND OrderState NOT IN(10,50,82)
GROUP BY JobRecID) del
ON del.JobRecID = ord.JobRecID

LEFT JOIN(SELECT JobRecID, SUM(ServicePartnerPayTotal) lhcost
FROM dbo.tagnet_appointmentspn_orders
WHERE JobType = 'linehaul'
AND BillingStatusCode ='I'
AND OrderState NOT IN(10,50,82)
AND (ServicePartnerPayTotal != 0 OR ServicePartnerPayTotal is not null)
GROUP BY JobRecID) lh
ON lh.JobRecID = ord.JobRecID

LEFT JOIN(SELECT JobRecID,  SUM(ServicePartnerPayTotal) vpcost
FROM dbo.tagnet_appointmentspn_orders
WHERE JobType = 'vendor_pickup'
AND BillingStatusCode ='I'
AND OrderState NOT IN(10,50,82)
GROUP BY JobRecID, serviceproviderID) vp
ON vp.JobRecID = ord.JobRecID

LEFT JOIN(SELECT JobRecID, SUM(ServicePartnerPayTotal) rpcost
FROM dbo.tagnet_appointmentspn_orders
WHERE JobType = 'pickup'
AND BillingStatusCode ='I'
AND OrderState NOT IN(10,50,82)
GROUP BY JobRecID) rp
ON rp.JobRecID = ord.JobRecID

LEFT JOIN(SELECT JobRecID, SUM(ServicePartnerPayTotal) blcost
FROM dbo.tagnet_appointmentspn_orders
WHERE JobType IN('billing', 'Tracking', 'Null', 'NULL','attempt', 'N/A')
AND BillingStatusCode ='I'
AND OrderState NOT IN(10,50,82)
GROUP BY JobRecID) bl
ON bl.JobRecID = ord.JobRecID

LEFT JOIN(SELECT JobRecID, SUM(ServicePartnerPayTotal) crcost
FROM dbo.tagnet_appointmentspn_orders
WHERE JobType = 'crossdock'
AND BillingStatusCode ='I'
AND OrderState NOT IN(10,50,82)
GROUP BY JobRecID) cr
ON cr.JobRecID = ord.JobRecID

LEFT JOIN(SELECT JobRecID
FROM tagnet_AppointmentSPN_OrderAccessorials
WHERE AccessorialCode = 'Free Astray'
GROUP BY JobRecID) fa
ON fa.JobRecID = ord.JobRecID

LEFT JOIN(SELECT JobRecID, SUM(AccessorialCostAmount) spccost
FROM tagnet_AppointmentSPN_OrderAccessorials
WHERE AccessorialCode = 'Special Pay'
GROUP BY JobRecID) spc
ON spc.JobRecID = ord.JobRecID

LEFT JOIN(SELECT JobRecID, 
SUM(CASE WHEN AccessorialCode = 'Transportation Surcharge' THEN AccessorialRevenueAmount ELSE 0 END) TS_Rev,
SUM(CASE WHEN AccessorialCode = 'Transportation Surcharge' THEN AccessorialCostAmount ELSE 0 END) TS_Cost,

SUM(CASE WHEN AccessorialCode = 'Insurance' THEN AccessorialRevenueAmount ELSE 0 END) INS_Rev,
SUM(CASE WHEN AccessorialCode = 'Insurance' THEN AccessorialCostAmount ELSE 0 END) INS_Cost,

SUM(CASE WHEN  AccessorialCode = 'Packaging' THEN AccessorialRevenueAmount ELSE 0 END) PCK_Rev,
SUM(CASE WHEN  AccessorialCode = 'Packaging' THEN AccessorialCostAmount ELSE 0 END) PCK_Cost,

SUM(CASE WHEN AccessorialCode = 'Disposal' THEN AccessorialRevenueAmount ELSE 0 END) Disp_Rev,
SUM(CASE WHEN AccessorialCode = 'Disposal' THEN AccessorialCostAmount ELSE 0 END) Disp_Cost,

SUM(CASE WHEN AccessorialCode =  'Attempt' THEN AccessorialRevenueAmount ELSE 0 END) Atpmt_Rev,
SUM(CASE WHEN AccessorialCode = 'Attempt' THEN AccessorialCostAmount ELSE 0 END) Atpmt_Cost,

SUM(CASE WHEN AccessorialCode NOT IN ('Attempt', 'Disposal', 'Packaging', 'Insurance', 'Transportation Surcharge', 'Transportation', 'Special Pay') THEN AccessorialRevenueAmount ELSE 0 END) Othr_Rev,
SUM(CASE WHEN AccessorialCode NOT IN ('Attempt', 'Disposal', 'Packaging', 'Insurance', 'Transportation Surcharge', 'Transportation', 'Special Pay') THEN AccessorialCostAmount ELSE 0 END) Othr_Cost

FROM tagnet_AppointmentSPN_OrderAccessorials
--WHERE AccessorialCode = 'Special Pay'
GROUP BY JobRecID) oa2
ON oa2.JobRecID = ord.JobRecID

WHERE BillingStatusCode ='I'
AND OrderState NOT IN(10,50,82)
AND DATEPART(m, poh.BillingSubmissionDate) = DATEPART(m, DATEADD(m, -1, GETDATE()))
AND DATEPART(yyyy, poh.BillingSubmissionDate) = DATEPART(yyyy, DATEADD(m, -1, GETDATE()))

AND (ord.PartnerID = @PartnerID OR @PartnerID IS NULL)


-- Rating Mistake
AND ord.PartnerPrimaryOrderID != '9026357542'
AND ord.PartnerPrimaryOrderID != '9027630471'


GROUP BY
partners.PartnerName,
partners.PartnerID,
poh.ShipperName,
ord.PartnerPrimaryOrderID,
poh.DateAdded,
poh.BillingSubmissionDate,
LastDL.OrderStatus,
LastDL.servicelevel,
ld.City,
ld.state,
ld.Zipcode,
ul.City,
ul.state,
ul.Zipcode,
geoZ.Zone,
pfi.ONBPieces,
LastDL.totalweight,
pfi.Wgt,
pfi.QBFT

HAVING ISNULL(SUM(ord.CustomerInvoiceAmount),0) > 0
OR ISNULL(SUM(ServicePartnerPayTotal),0) > 0

ORDER BY
partners.PartnerName,
poh.BillingSubmissionDate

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
recipients = ['user_17a4fe@example.com','user_859376@example.com' ]
subject = "Profit Report"
body = "Hello,\n\n Here is the Profit Report for last month"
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


		writer.save()

def Main():
	x = TagnetData(server, database, username2, password2, sql)
	x.StoredProcedure2Csv()

	y = XlsxWriter(csvfile, excelfile)
	y.Excel()

	z = Email(smtp, port, fromaddr , recipients , subject , body , attachmentname)
	z.Email_data()

Main()