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
        par.partnername,
        par.partnerid,
	cops.HIInvoiceNo InvoiceNo,
        cops.customernumber,
	j2c.COPSControlNumber ControlNumber,
	ord.PartnerPrimaryOrderID,
	poh.Reference1,
	poh.Reference2,
	CAST(poh.DateAdded as date) DateAdded,
	CAST(onb.minob as date) [Onboard/FirstScan],
	CAST(dl.maxdl as date) POD,
	CAST(Cops.HIInvoiceDate as date) InvoiceDate,
	ld.city [OR City],
	ld.state [OR State],
	ld.zipcode [OR Zip],
	ul.city [DL City],
	ul.state [DL State],
	ul.zipcode [DL Zip],

	/*ISNULL(
		STUFF((SELECT ', '+ ord2.ServiceLevel
			FROM dbo.tagnet_AppointmentSPN_orders ord2
			WHERE ord2.partnerprimaryorderid = ord.partnerprimaryorderid
			AND jobtype = 'delivery'
			AND OrderState NOT IN(10,50,82)
			GROUP BY ord2.partnerprimaryorderid, ord2.ServiceLevel
			FOR xml PATH ('')), 1, 1, ''),

		STUFF((SELECT ', '+ ord2.ServiceLevel
			FROM dbo.tagnet_AppointmentSPN_orders ord2
			WHERE ord2.partnerprimaryorderid = ord.partnerprimaryorderid
			AND jobtype = 'pickup'
			AND OrderState NOT IN(10,50,82)
			GROUP BY ord2.partnerprimaryorderid, ord2.ServiceLevel
			FOR xml PATH ('')), 1, 1, '')
	) ServiceLevel,*/

	ISNULL(
		STUFF((SELECT ', '+ ord2.ServiceProviderID
			FROM dbo.tagnet_AppointmentSPN_orders ord2
			WHERE ord2.partnerprimaryorderid = ord.partnerprimaryorderid
			AND jobtype = 'delivery'
			AND OrderState NOT IN(10,50,82)
			GROUP BY ord2.partnerprimaryorderid, ord2.ServiceProviderID
			FOR xml PATH ('')), 1, 1, ''),

		STUFF((SELECT ', '+ ord2.ServiceProviderID
			FROM dbo.tagnet_AppointmentSPN_orders ord2
			WHERE ord2.partnerprimaryorderid = ord.partnerprimaryorderid
			AND jobtype = 'pickup'
			AND OrderState NOT IN(10,50,82)
			GROUP BY ord2.partnerprimaryorderid, ord2.ServiceProviderID
			FOR xml PATH ('')), 1, 1, '')
	) ServiceProviderID,

	pfi.QuantityOnboarded OnbPieces,
	pfi.Weight Weight,
	pfi.Qbft CubicFeet,
	isnull(oer.FinalCuFt, pfi.qbft) [Cubiscan],
	
	Cops.Total [Total] ,
	--SUM(ISNULL(RevenueAddOns,0)) AddOnTotal,
	SUM(ISNULL(RevenueBaseRate,0)) Base, 
	SUM(ISNULL(oa.Transportation,0)) Transportation,
	SUM(ISNULL(RevenueBeyond,0)) Beyond,
	SUM(ISNULL(RevenueFSC,0)) As FSC,
	--SUM(ISNULL(RevenueTechnology,0)) Other,
	
	
	
	--sum(isnull(RevenueAddOns,0)) AddOns,
	
	
	--SUM(ISNULL(RevenueAddOns,0)) - SUM(ISNULL(oa.Transportation,0)) Accessorials,
	sum(isnull(oacc.aca,0)) AdditonalLabor,
	sum(isnull(oacc2.aca,0)) Attempt,
	sum(isnull(oacc3.aca,0)) DimReweigh,
	sum(isnull(oacc4.aca,0)) Disposal,
	sum(isnull(oacc8.aca,0)) [Mattress Disposal],
	
	sum(isnull(oacc7.aca,0)) Packaging,
	
	sum(isnull(oacc9.aca,0)) Redelivery,
	sum(isnull(oacc10.aca,0)) [Small Truck],
	sum(isnull(oacc11.aca,0)) Stairs,
	sum(isnull(oacc12.aca,0)) Storage,
	sum(isnull(oacc14.aca,0)) [Time On Site],
	sum(isnull(oacc13.aca,0)) [Time Stop],
	
	sum(isnull(oacc6.aca,0)) TransportationSurcharge,
	sum(isnull(oacc5.aca,0)) Others
	

	--mi.Note

	FROM tagnet_AppointmentSPN_Orders ord

	LEFT JOIN dbo.tagnet_AppointmentSPN_Partners par on par.PartnerID = ord.partnerID

	LEFT JOIN dbo.tagnet_AppointmentSPN_PartnerOrderHeaders poh on poh.PartnerPrimaryOrderID = ord.PartnerPrimaryOrderID

	JOIN tagnet_AppointmentSPN_JobRecID2COPSControlNumber j2c on j2c.JobRecID = ord.JobRecID

	LEFT JOIN (SELECT b.JobRecID, 
			SUM(a.AccessorialRevenueAmount) Transportation
			FROM tagnet_AppointmentSPN_OrderAccessorials a
			INNER JOIN tagnet_AppointmentSPN_Orders b on b.JobRecID = a.JobRecID
			WHERE  a.AccessorialCode = 'Transportation'
			GROUP BY b.JobRecID
		) oa on oa.JobRecID = ord.jobrecid
	
	JOIN (SELECT ControlNumber,
                        customernumber,
			HIInvoiceDate,
			HIInvoiceNo,
			RateAmount01+RateAmount02+RateAmount03+RateAmount04+RateAmount05+RateAmount06+RateAmount07+RateAmount08+RateAmount09+RateAmount10+RateAmount11 Total
			FROM dbo.tagnet_COPS_OrderFile
			WHERE StatusCode = 'H'
			AND (RateAmount01+RateAmount02+RateAmount03+RateAmount04+RateAmount05+RateAmount06+RateAmount07+RateAmount08+RateAmount09+RateAmount10+RateAmount11) != 0
			and CustomerNumber in ('30007', '30070')
			AND HIInvoiceDate >= getdate()-8
			AND HIInvoiceDate < getdate()-1
		) cops on cops.ControlNumber = j2c.COPSControlNumber

	LEFT JOIN (SELECT partnerprimaryorderid, 
			AddressType, 
			Name, 
			City, 
			State, 
			Zipcode
			FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints
			WHERE Addresstype = 'LD'
		) LD on ord.PartnerPrimaryOrderID = LD.PartnerPrimaryOrderID

	LEFT JOIN (SELECT partnerprimaryorderid, 
			AddressType, 
			Name, 
			City, 
			State, 
			Zipcode
			FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints
			WHERE Addresstype = 'UL'
		) UL on ord.PartnerPrimaryOrderID = UL.PartnerPrimaryOrderID

	LEFT JOIN (SELECT 
			partnerprimaryorderid,
			SUM(QuantityOnboarded) QuantityOnboarded,
			SUM(Weight) Weight,
			SUM(Qbft) Qbft
			FROM tagnet_AppointmentSPN_PartnerFreightItems
			GROUP BY partnerprimaryorderid
		) pfi on pfi.PartnerPrimaryOrderID = ord.PartnerPrimaryOrderID

	LEFT JOIN (SELECT PartnerPrimaryOrderID, MAX(DLActualArrive) maxdl
			FROM tagnet_AppointmentSPN_Orders
			WHERE jobtype  = 'delivery'
			AND OrderState NOT IN(10,50,82)
			GROUP BY PartnerPrimaryOrderID
		) dl on dl.partnerprimaryorderid = ord.partnerprimaryorderid

	LEFT JOIN (SELECT PartnerPrimaryOrderID, MIN(MovementDate) minob 
		FROM tagnet_AppointmentSPN_OrderMovementEvents ome
		JOIN tagnet_AppointmentSPN_Orders o ON o.JobRecID = ome.JobRecID 
		--WHERE MovementCode = 'SetOnboardScan'
		GROUP BY PartnerPrimaryOrderID
		) onb on onb.PartnerPrimaryOrderID = ord.PartnerPrimaryOrderID

	/*OUTER APPLY (SELECT TOP 1 pon.partnerprimaryorderid, pon.note
	FROM tagnet_AppointmentSPN_PartnerOrderNotes pon
	WHERE notecode = 'Distance'
	AND ord.PartnerPrimaryOrderID = pon.PartnerPrimaryOrderID
	) mi*/

	left join (select PartnerPrimaryOrderID, sum(FinalCuFt) FinalCuFt
	 FROM dbo.tagnet_Cubiscan_FreightDIMS oer
	 group by PartnerPrimaryOrderId
	 ) oer on oer.PartnerPrimaryOrderID = ord.PartnerPrimaryOrderID

	

	 outer apply (select sum(AccessorialRevenueAmount) aca
	 from dbo.tagnet_AppointmentSPN_OrderAccessorials oacc
	 where oacc.JobRecID = ord.JobRecID
	-- AND ord.jobtype = 'Delivery'
	 and AccessorialCode = 'Additional Labor') oacc

	 outer apply (select sum(AccessorialRevenueAmount) aca
	 from dbo.tagnet_AppointmentSPN_OrderAccessorials oacc
	 where oacc.JobRecID = ord.JobRecID
	-- AND ord.jobtype = 'Delivery'
	 and AccessorialCode = 'Attempt') oacc2

	  outer apply (select sum(AccessorialRevenueAmount) aca
	 from dbo.tagnet_AppointmentSPN_OrderAccessorials oacc
	 where oacc.JobRecID = ord.JobRecID
	-- AND ord.jobtype = 'Delivery'
	 and AccessorialCode = 'DIM Reweigh') oacc3

	  outer apply (select sum(AccessorialRevenueAmount) aca
	 from dbo.tagnet_AppointmentSPN_OrderAccessorials oacc
	 where oacc.JobRecID = ord.JobRecID
	 --AND ord.jobtype = 'Delivery'
	 and AccessorialCode = 'Disposal') oacc4

	   outer apply (select sum(AccessorialRevenueAmount) aca
	 from dbo.tagnet_AppointmentSPN_OrderAccessorials oacc
	 where oacc.JobRecID = ord.JobRecID
	-- AND ord.jobtype = 'Delivery'
	 and AccessorialCode = 'Transportation Surcharge') oacc6


	 outer apply (select sum(AccessorialRevenueAmount) aca
	 from dbo.tagnet_AppointmentSPN_OrderAccessorials oacc
	 where oacc.JobRecID = ord.JobRecID
	-- AND ord.jobtype = 'Delivery'
	 and AccessorialCode = 'Packaging') oacc7

	  outer apply (select sum(AccessorialRevenueAmount) aca
	 from dbo.tagnet_AppointmentSPN_OrderAccessorials oacc
	 where oacc.JobRecID = ord.JobRecID
	-- AND ord.jobtype = 'Delivery'
	 and AccessorialCode = 'Mattress Disposal') oacc8

	   outer apply (select sum(AccessorialRevenueAmount) aca
	 from dbo.tagnet_AppointmentSPN_OrderAccessorials oacc
	 where oacc.JobRecID = ord.JobRecID
	-- AND ord.jobtype = 'Delivery'
	 and AccessorialCode = 'Redelivery') oacc9

	   outer apply (select sum(AccessorialRevenueAmount) aca
	 from dbo.tagnet_AppointmentSPN_OrderAccessorials oacc
	 where oacc.JobRecID = ord.JobRecID
	-- AND ord.jobtype = 'Delivery'
	 and AccessorialCode = 'Small Truck') oacc10

	   outer apply (select sum(AccessorialRevenueAmount) aca
	 from dbo.tagnet_AppointmentSPN_OrderAccessorials oacc
	 where oacc.JobRecID = ord.JobRecID
	-- AND ord.jobtype = 'Delivery'
	 and AccessorialCode = 'Stairs') oacc11

	  outer apply (select sum(AccessorialRevenueAmount) aca
	 from dbo.tagnet_AppointmentSPN_OrderAccessorials oacc
	 where oacc.JobRecID = ord.JobRecID
	-- AND ord.jobtype = 'Delivery'
	 and AccessorialCode = 'Storage') oacc12

	 outer apply (select sum(AccessorialRevenueAmount) aca
	 from dbo.tagnet_AppointmentSPN_OrderAccessorials oacc
	 where oacc.JobRecID = ord.JobRecID
	-- AND ord.jobtype = 'Delivery'
	 and AccessorialCode = 'Time Stop') oacc13

	 outer apply (select sum(AccessorialRevenueAmount) aca
	 from dbo.tagnet_AppointmentSPN_OrderAccessorials oacc
	 where oacc.JobRecID = ord.JobRecID
	-- AND ord.jobtype = 'Delivery'
	 and AccessorialCode = 'Time on site') oacc14

	 --packaging
	 --mattress disposal
	
	 --redelivery
	 --small truck
	 --Stairs
	 --Storage
	 --Time Stop 


	  outer apply (select sum(AccessorialRevenueAmount) aca
	 from dbo.tagnet_AppointmentSPN_OrderAccessorials oacc
	 where oacc.JobRecID = ord.JobRecID
	-- AND ord.jobtype = 'Delivery'
	 and AccessorialCode not in  ('Disposal', 'DIM Reweigh','Attempt','Additional Labor', 'Transportation', 'Transportation Surcharge', 'Packaging', 'Mattress Disposal', 'Redelivery', 'Small Truck', 'Stairs', 'Storage', 'Time Stop', 'Time on site')) oacc5

	
	--WHERE ord.PartnerPrimaryOrderID = '40U13279'

	--cubiscan registered column and billing column
	--Accessorials break them out 
	--Tableau Report

	GROUP BY 
        par.partnername,
        par.partnerid,
	cops.HIInvoiceNo,
	j2c.COPSControlNumber,
	ord.PartnerPrimaryOrderID,
	dl.maxdl,
	onb.minob,
	poh.DateAdded,
	poh.Reference1,
	poh.Reference2,
        cops.customernumber,
	ld.city,
	ld.state,
	ld.zipcode,
	ul.city,
	ul.state,
	ul.zipcode,
	pfi.QuantityOnboarded,
	pfi.Weight,
	oer.FinalCuFt,
	pfi.Qbft,
	Cops.HIInvoiceDate,
	Cops.Total
	--mi.Note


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
fromaddr = 'user_b3a797@example.com'
recipients = ['user_8b05c5@example.com','user_504252@example.com']
#recipients = ['user_9aafb3@example.com']
#recipients = []
subject = "Freight Club Invoice Report " + yesterday.strftime('%m/%d/%y')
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
	   # server.starttls()
	    server.login(fromaddr, password)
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