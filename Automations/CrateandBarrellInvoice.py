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
custid = '30021'
#fromdate = date.today() - timedelta(30)
#todate =  date.today()
sqlprocedure = "tagnet_Parker_SPNCustomerInvoiceDetails4"
sqlparams = custid #[custid, fromdate, todate]
sql = '''
 
DECLARE @StartDate DATETIME
	,@EndDate DATETIME
	,@CustID INT

SET @StartDate = GETDATE() - 15
SET @EndDate = GETDATE() - 1
SET @CustID = '30021'
;
WITH Accessorials as 
(

	SELECT   a.JobRecID,SUM( CASE WHEN a.AccessorialCode ='Additional Labor 'THEN (COALESCE(a.AccessorialRevenueAmount,0)) else 0 END ) AS AdditonalLabor,
	SUM( CASE WHEN a.AccessorialCode ='Attempt 'THEN (COALESCE(a.AccessorialRevenueAmount,0)) else 0 END ) AS Attempt,
	SUM( CASE WHEN a.AccessorialCode ='DIM Reweigh 'THEN (COALESCE(a.AccessorialRevenueAmount,0)) else 0 END ) AS DimReweigh,
	SUM( CASE WHEN a.AccessorialCode ='Disposal 'THEN (COALESCE(a.AccessorialRevenueAmount,0)) else 0 END ) AS Disposal,
	SUM( CASE WHEN a.AccessorialCode ='Mattress Disposal 'THEN (COALESCE(a.AccessorialRevenueAmount,0)) else 0 END ) AS MattressDisposal,
	SUM( CASE WHEN a.AccessorialCode ='Packaging 'THEN (COALESCE(a.AccessorialRevenueAmount,0)) else 0 END ) AS Packaging,
	SUM( CASE WHEN a.AccessorialCode ='Redelivery 'THEN (COALESCE(a.AccessorialRevenueAmount,0)) else 0 END ) AS Redelivery,
	SUM( CASE WHEN a.AccessorialCode ='Small Truck 'THEN (COALESCE(a.AccessorialRevenueAmount,0)) else 0 END ) AS SmallTruck,
	SUM( CASE WHEN a.AccessorialCode ='Stairs 'THEN (COALESCE(a.AccessorialRevenueAmount,0)) else 0 END ) AS Stairs,
	SUM( CASE WHEN a.AccessorialCode ='Storage 'THEN (COALESCE(a.AccessorialRevenueAmount,0)) else 0 END ) AS Storage,
	SUM( CASE WHEN a.AccessorialCode ='Time on site 'THEN (COALESCE(a.AccessorialRevenueAmount,0)) else 0 END ) AS TimeOnSite,
	SUM( CASE WHEN a.AccessorialCode ='Time Stop 'THEN (COALESCE(a.AccessorialRevenueAmount,0)) else 0 END ) AS TimeStop,
	SUM( CASE WHEN a.AccessorialCode ='Transportation Surcharge 'THEN (COALESCE(a.AccessorialRevenueAmount,0)) else 0 END ) AS TransportationSurcharge,
	SUM( CASE WHEN a.AccessorialCode ='Other (Note Required) 'THEN (COALESCE(a.AccessorialRevenueAmount,0)) else 0 END ) AS Others,
	MAX( CASE WHEN a.AccessorialCode ='Additional Labor' THEN (a.ApprovedBy) ELSE '' END ) AS ApprovedByAdditonalLabor,
	MAX( CASE WHEN a.AccessorialCode ='Attempt' THEN (a.ApprovedBy) ELSE '' END ) AS ApprovedByAttempt,
	MAX( CASE WHEN a.AccessorialCode ='DIM Reweigh' THEN (a.ApprovedBy) ELSE '' END ) AS ApprovedByDimReweigh,
	MAX( CASE WHEN a.AccessorialCode ='Disposal' THEN (a.ApprovedBy) ELSE '' END ) AS ApprovedByDisposal,
	MAX( CASE WHEN a.AccessorialCode ='Mattress Disposal' THEN (a.ApprovedBy) ELSE '' END ) AS ApprovedByMattressDisposal,
	MAX( CASE WHEN a.AccessorialCode ='Packaging' THEN (a.ApprovedBy) ELSE '' END ) AS ApprovedByPackaging,
	MAX( CASE WHEN a.AccessorialCode ='Redelivery' THEN (a.ApprovedBy) ELSE '' END ) AS ApprovedByRedelivery,
	MAX( CASE WHEN a.AccessorialCode ='Small Truck' THEN (a.ApprovedBy) ELSE '' END ) AS ApprovedBySmallTruck,
	MAX( CASE WHEN a.AccessorialCode ='Stairs' THEN (a.ApprovedBy) ELSE '' END ) AS ApprovedByStairs,
	MAX( CASE WHEN a.AccessorialCode ='Storage' THEN (a.ApprovedBy) ELSE '' END ) AS ApprovedByStorage,
	MAX( CASE WHEN a.AccessorialCode ='Time on site' THEN (a.ApprovedBy) ELSE '' END ) AS ApprovedByTimeOnSite,
	MAX( CASE WHEN a.AccessorialCode ='Time Stop' THEN (a.ApprovedBy) ELSE '' END ) AS ApprovedByTimeStop,
	MAX( CASE WHEN a.AccessorialCode ='Transportation Surcharge' THEN (a.ApprovedBy) ELSE '' END ) AS ApprovedByTransportationSurcharge,
	MAX( CASE WHEN a.AccessorialCode ='Other (Note Required)' THEN (a.ApprovedBy) ELSE '' END ) AS ApprovedByOthers
	FROM tagnet_AppointmentSPN_Orders ord
	inner JOIN dbo.tagnet_AppointmentSPN_Partners par 
		ON par.PartnerID = ord.partnerID
	inner JOIN dbo.tagnet_AppointmentSPN_PartnerOrderHeaders poh 
		ON poh.PartnerPrimaryOrderID = ord.PartnerPrimaryOrderID
	inner JOIN tagnet_AppointmentSPN_JobRecID2COPSControlNumber j2c 
		ON j2c.JobRecID = ord.JobRecID
	inner JOIN (
		SELECT ControlNumber
			,HIInvoiceDate
			,HIInvoiceNo
			,RateAmount01 + RateAmount02 + RateAmount03 + RateAmount04 + RateAmount05 + RateAmount06 + RateAmount07 + RateAmount08 + RateAmount09 + RateAmount10 + RateAmount11 Total
		FROM dbo.tagnet_COPS_OrderFile
		WHERE StatusCode = 'H'
			AND (RateAmount01 + RateAmount02 + RateAmount03 + RateAmount04 + RateAmount05 + RateAmount06 + RateAmount07 + RateAmount08 + RateAmount09 + RateAmount10 + RateAmount11) != 0
			AND CustomerNumber = @CustID
			AND HIInvoiceDate >= @StartDate
			AND HIInvoiceDate < DATEADD(DAY, 1, @EndDate)
		) cops ON cops.ControlNumber = j2c.COPSControlNumber
	JOIN  
	(
	select JobRecID, AccessorialCode,
	case when AccessorialQty is null 
		then AccessorialRevenueAmount
		else AccessorialQty*AccessorialRevenueAmount
	end as AccessorialRevenueAmount,
	ApprovedBy,a.AccessorialQty
	from tagnet_AppointmentSPN_OrderAccessorials a
	where a.AccessorialRevenueAmount is not null 
	and a.AccessorialRevenueAmount <> 0
	and case when AccessorialQty is null 
		then AccessorialRevenueAmount
		else AccessorialQty*AccessorialRevenueAmount
	end <>0
	) a
		ON ord.JobRecID = a.JobRecID
	group by  a.JobRecID
)
SELECT par.PartnerName
	,cops.HIInvoiceNo InvoiceNo
	,j2c.COPSControlNumber ControlNumber
	,ord.PartnerPrimaryOrderID
	,poh.Reference1
	,poh.Reference2
	,CAST(poh.DateAdded AS DATE) DateAdded
	,CAST(onb.minob AS DATE) [Onboard/FirstScan]
	,CAST(dl.maxdl AS DATE) POD
	,CAST(Cops.HIInvoiceDate AS DATE) InvoiceDate
	,ld.city [OR City]
	,ld.STATE [OR State]
	,ld.zipcode [OR Zip]
	,lastdl.dlName
	,ul.city [DL City]
	,ul.STATE [DL State]
	,ul.zipcode [DL Zip]
	,GeoZ.Distance
	,min(r.Reference) as [Store Number]
	--(select ld.zipcodeas as zip1 , ul.zipcode as zip2, ST_DISTANCE(zip1.geog, zip2.geog) distance
	--from 'fh-bigquery.gis.zipcodes' zip1, 'fh-bigquery.gis.zipcodes' zip2 where zip1 != zip2) [mileage]
	,ISNULL(STUFF((
				SELECT ', ' + ord2.ServiceLevel
				FROM dbo.tagnet_AppointmentSPN_orders ord2
				WHERE ord2.partnerprimaryorderid = ord.partnerprimaryorderid
					AND jobtype = 'delivery'
					AND OrderState NOT IN (
						10
						,50
						,82
						)
				GROUP BY ord2.partnerprimaryorderid
					,ord2.ServiceLevel
				FOR XML PATH('')
				), 1, 1, ''), STUFF((
				SELECT ', ' + ord2.ServiceLevel
				FROM dbo.tagnet_AppointmentSPN_orders ord2
				WHERE ord2.partnerprimaryorderid = ord.partnerprimaryorderid
					AND jobtype = 'pickup'
					AND OrderState NOT IN (
						10
						,50
						,82
						)
				GROUP BY ord2.partnerprimaryorderid
					,ord2.ServiceLevel
				FOR XML PATH('')
				), 1, 1, '')) ServiceLevel
	,ISNULL(STUFF((
				SELECT ', ' + ord2.ServiceProviderID
				FROM dbo.tagnet_AppointmentSPN_orders ord2
				WHERE ord2.partnerprimaryorderid = ord.partnerprimaryorderid
					AND jobtype = 'delivery'
					AND OrderState NOT IN (
						10
						,50
						,82
						)
				GROUP BY ord2.partnerprimaryorderid
					,ord2.ServiceProviderID
				FOR XML PATH('')
				), 1, 1, ''), STUFF((
				SELECT ', ' + ord2.ServiceProviderID
				FROM dbo.tagnet_AppointmentSPN_orders ord2
				WHERE ord2.partnerprimaryorderid = ord.partnerprimaryorderid
					AND jobtype = 'pickup'
					AND OrderState NOT IN (
						10
						,50
						,82
						)
				GROUP BY ord2.partnerprimaryorderid
					,ord2.ServiceProviderID
				FOR XML PATH('')
				), 1, 1, '')) ServiceProviderID
	,pfi.QuantityOnboarded OnbPieces
	,pfi.Weight Weight
	,pfi.Qbft CubicFeet
	,Cops.Total
	,SUM(ISNULL(RevenueAddOns, 0)) AddOnTotal
	,SUM(ISNULL(RevenueBaseRate, 0)) Base
	,SUM(ISNULL(RevenueBeyond, 0)) Beyond
	,SUM(ISNULL(RevenueTechnology, 0)) Other
	,SUM(ISNULL(RevenueFSC, 0)) AS FSC
	,SUM(ISNULL(oa.Transportation, 0)) Transportation
	,SUM(ISNULL(RevenueAddOns, 0)) - SUM(ISNULL(oa.Transportation, 0)) Accessorials
	,
	--SUM(ISNULL(RevenueAddOns,0) - Transportation) Accessorials,
	STUFF((
			SELECT REPLICATE(STUFF(sk.Sku, 1, 0, ', '), sk.Quantity)
			FROM dbo.tagnet_AppointmentSPN_PartnerFreightItems sk
			WHERE sk.PartnerPrimaryOrderID = ord.partnerprimaryorderid
			FOR XML PATH('')
			), 1, 1, '') Skus
	,
	--Added By Qamar on 30th December 2025 
sum( acc.AdditonalLabor) as AdditonalLabor, MAX( acc.ApprovedByAdditonalLabor) as ApprovedByAdditonalLabor,
sum( acc.Attempt) as Attempt, MAX( acc.ApprovedByAttempt) as ApprovedByAttempt,
sum( acc.DimReweigh) as DimReweigh, MAX( acc.ApprovedByDimReweigh) as ApprovedByDimReweigh,
sum( acc.Disposal) as Disposal, MAX( acc.ApprovedByDisposal) as ApprovedByDisposal,
sum( acc.MattressDisposal) as MattressDisposal, MAX( acc.ApprovedByMattressDisposal) as ApprovedByMattressDisposal,
sum( acc.Packaging) as Packaging, MAX( acc.ApprovedByPackaging) as ApprovedByPackaging,
sum( acc.Redelivery) as Redelivery, MAX( acc.ApprovedByRedelivery) as ApprovedByRedelivery,
sum( acc.SmallTruck) as SmallTruck, MAX( acc.ApprovedBySmallTruck) as ApprovedBySmallTruck,
sum( acc.Stairs) as Stairs, MAX( acc.ApprovedByStairs) as ApprovedByStairs,
sum( acc.Storage) as Storage, MAX( acc.ApprovedByStorage) as ApprovedByStorage,
sum( acc.TimeOnSite) as TimeOnSite, MAX( acc.ApprovedByTimeOnSite) as ApprovedByTimeOnSite,
sum( acc.TimeStop) as TimeStop, MAX( acc.ApprovedByTimeStop) as ApprovedByTimeStop,
sum( acc.TransportationSurcharge) as TransportationSurcharge, MAX( acc.ApprovedByTransportationSurcharge) as ApprovedByTransportationSurcharge,
sum( acc.Others) as Others, MAX( acc.ApprovedByOthers) as ApprovedByOthers
	
FROM tagnet_AppointmentSPN_Orders ord
LEFT JOIN [dbo].[tagnet_AppointmentSPN_PartnerOrderAdditionalReferences] r
	on ord.PartnerPrimaryOrderID=r.PartnerPrimaryOrderID
	and ReferenceID=2
LEFT JOIN dbo.tagnet_AppointmentSPN_Partners par 
	ON par.PartnerID = ord.partnerID
LEFT JOIN dbo.tagnet_AppointmentSPN_PartnerOrderHeaders poh 
	ON poh.PartnerPrimaryOrderID = ord.PartnerPrimaryOrderID
JOIN tagnet_AppointmentSPN_JobRecID2COPSControlNumber j2c 
	ON j2c.JobRecID = ord.JobRecID
LEFT JOIN (
	SELECT b.JobRecID
		,SUM(a.AccessorialRevenueAmount) Transportation
	FROM tagnet_AppointmentSPN_OrderAccessorials a
	INNER JOIN tagnet_AppointmentSPN_Orders b 
		ON b.JobRecID = a.JobRecID
	WHERE a.AccessorialCode = 'Transportation'
	GROUP BY b.JobRecID
	) oa ON oa.JobRecID = ord.jobrecid
LEFT JOIN Accessorials acc
	on ord.JobRecID=acc.JobRecID
JOIN (
	SELECT ControlNumber
		,HIInvoiceDate
		,HIInvoiceNo
		,RateAmount01 + RateAmount02 + RateAmount03 + RateAmount04 + RateAmount05 + RateAmount06 + RateAmount07 + RateAmount08 + RateAmount09 + RateAmount10 + RateAmount11 Total
	FROM dbo.tagnet_COPS_OrderFile
	WHERE StatusCode = 'H'
		AND (RateAmount01 + RateAmount02 + RateAmount03 + RateAmount04 + RateAmount05 + RateAmount06 + RateAmount07 + RateAmount08 + RateAmount09 + RateAmount10 + RateAmount11) != 0
		AND CustomerNumber = @CustID
		-- AND HIInvoiceNo = 1246880
		AND HIInvoiceDate >= @StartDate
		AND HIInvoiceDate < DATEADD(DAY, 1, @EndDate)
	) cops 
ON cops.ControlNumber = j2c.COPSControlNumber
LEFT JOIN (
	SELECT partnerprimaryorderid
		,AddressType
		,Name
		,City
		,STATE
		,Zipcode
	FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints
	WHERE Addresstype = 'LD'
	) LD ON ord.PartnerPrimaryOrderID = LD.PartnerPrimaryOrderID
LEFT JOIN (
	SELECT partnerprimaryorderid
		,AddressType
		,Name
		,City
		,STATE
		,Zipcode
	FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints
	WHERE Addresstype = 'UL'
	) UL ON ord.PartnerPrimaryOrderID = UL.PartnerPrimaryOrderID
LEFT JOIN (
	SELECT partnerprimaryorderid
		,SUM(QuantityOnboarded) QuantityOnboarded
		,SUM(Weight) Weight
		,SUM(Qbft) Qbft
	FROM tagnet_AppointmentSPN_PartnerFreightItems
	GROUP BY partnerprimaryorderid
	) pfi ON pfi.PartnerPrimaryOrderID = ord.PartnerPrimaryOrderID
LEFT JOIN (
	SELECT PartnerPrimaryOrderID
		,MAX(DLActualArrive) maxdl
	FROM tagnet_AppointmentSPN_Orders
	WHERE jobtype = 'delivery'
		AND OrderState NOT IN (
			10
			,50
			,82
			)
	GROUP BY PartnerPrimaryOrderID
	) dl ON dl.partnerprimaryorderid = ord.partnerprimaryorderid
LEFT JOIN (
	SELECT PartnerPrimaryOrderID
		,MIN(MovementDate) minob
	FROM tagnet_AppointmentSPN_OrderMovementEvents ome
	JOIN tagnet_AppointmentSPN_Orders o ON o.JobRecID = ome.JobRecID
	--WHERE MovementCode = 'SetOnboardScan'
	GROUP BY PartnerPrimaryOrderID
	) onb ON onb.PartnerPrimaryOrderID = ord.PartnerPrimaryOrderID
--WHERE ord.PartnerPrimaryOrderID = '213U39329'
--Where ord.PartnerPrimaryOrderID IN ('213U39059', '213U39329')
--where ControlNumber = '41558047'
OUTER APPLY (
	SELECT TOP 1 a.PartnerPrimaryOrderID
		,a.ServiceLevel
		,DLName
		,a.OrderStatus
		,a.totalweight
		,DLZipcode
		,PUZipcode
		,PartnerID
	FROM dbo.tagnet_appointmentSPN_Orders a
	WHERE a.Jobtype = 'delivery'
		AND ord.PartnerPrimaryOrderID = a.PartnerPrimaryOrderID
		AND OrderState NOT IN (
			10
			,50
			,62
			,82
			)
	ORDER BY a.DLActualArrive DESC
	) LastDL
OUTER APPLY (
	SELECT TOP 1 Zone
		,CASE 
			WHEN GeoP.distance IS NULL
				THEN GeoZ.Distance
			ELSE GeoP.Distance
			END AS Distance
		,ord.PartnerID
	FROM dbo.tagnet_Geo_Zipcode2Zone AS GeoZ
	LEFT JOIN tagnet_Geo_Zipcode2AltDistanceByPartnerID GeoP ON GeoP.PartnerID = ord.PartnerID
		AND GeoP.Destination_Zipcode = lastDL.DLZipcode
	WHERE GeoZ.PartnerID = 2
		AND GeoZ.Destination_Zipcode = lastDL.DLZipcode
		AND GeoZ.Origin_Zipcode = lastDL.PUZipcode
	) AS GeoZ
GROUP BY cops.HIInvoiceNo
	,j2c.COPSControlNumber
	,ord.PartnerPrimaryOrderID
	,dl.maxdl
	,onb.minob
	,poh.DateAdded
	,poh.Reference1
	,poh.Reference2
	,ld.city
	,ld.STATE
	,ld.zipcode
	,ul.city
	,ul.STATE
	,ul.zipcode
	,pfi.QuantityOnboarded
	,pfi.Weight
	,pfi.Qbft
	,Cops.HIInvoiceDate
	,Cops.Total
	,GeoZ.Zone
	,GeoZ.Distance
	,par.PartnerName
	,lastdl.DLName
ORDER BY cops.HIInvoiceNo
 

'''

# Files
csvfile = 'E:\\Python code\\files\\'+sqlprocedure+'.csv'
excelfile = 'E:\\Python code\\files\\'+sqlprocedure+'.xlsx'

#Date Variables 
today = date.today()
yesterday = today - timedelta(days=1)
eightdaysago = yesterday - timedelta(days=6)

# Email Info
smtp = 'smtp-relay.example.com'
port = 25
fromaddr = 'user_b3a797@example.com'
recipients = ['user_17a4fe@example.com', 'user_cab8ed@example.com','user_3d5382@example.com']
#recipients = ['user_17a4fe@example.com', 'user_f374a7@example.com','user_408400@example.com','user_3d5382@example.com']
#recipients = ['user_408400@example.com']
subject = "Crate 7 Day Customer Invoice Detail " + eightdaysago.strftime('%m/%d/%y')+ " to "+ yesterday.strftime('%m/%d/%y')

tabname = "invoicedetail"
body = "Hello,\n\n Attached are the FragilePak Invoicing details for the past 7 days.\n\n Thank you!"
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
		# u TO x IS NOT DOLLARS JUST NUMBER 
		df = pd.read_csv(csvfile, encoding='utf-8')
		df.to_excel(writer, sheet_name=tabname, index=False, header=False, startrow=1)

		#Excel Formatting
		worksheet = writer.sheets[tabname]
		for col_num, value in enumerate(df.columns.values):
			worksheet.write(0, col_num, value, format3)
		worksheet.set_column('A:T', 14)
		worksheet.set_column('V:X', 12.5, format1)
		worksheet.set_column('Y:CB', 12.5, format5)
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