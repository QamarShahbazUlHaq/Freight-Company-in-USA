#Imports
import datetime
from datetime import date, timedelta, datetime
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


sql = '''

SELECT


cops.HIInvoiceNo [InvoiceNo],
cops.ControlNumber,
case when par.PartnerID = '304' then poh.Reference1 else  poh.PartnerPrimaryOrderID end [ProNumber/Tracking],
par.PartnerName,
ISNULL(poh.Reference1,cops.Reference) Reference1,
poh.Reference2,
STUFF((SELECT ', '+ ref.reference
from tagnet_AppointmentSPN_PartnerOrderAdditionalReferences ref
where ref.PartnerPrimaryOrderID = ord.PartnerPrimaryOrderID
group by ref.partnerprimaryorderid, ref.reference FOR xml PATH ('')), 1, 1, '') [Additional References],
CONVERT(varchar, DateAdded, 101) DateAdded,
CAST(onb.minob as date) [Onboard/FirstScan],
ISNULL(CONVERT(varchar, MAX(dl.maxdl), 101), CONVERT(varchar, cops.DLActualDate, 101)) POD,
CONVERT(varchar, cops.HIInvoiceDate, 101) [InvoiceDate],
ld.city [OR City],
ld.State [OR State],
ld.zipcode [OR Zip],
ul.city [DL City],
ul.state [DL State],
ul.zipcode [DL Zip],
ISNULL(poh.ServiceLevel, cops.ServiceType) ServiceLevel,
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
) [FC],

pfi.QuantityOnboarded,
pfi.Weight,
pfi.Qbft,
--cops2.Rate10 [Rate10(FSC)],
cops2.TotalCharges TotalCharges,
--SUM(ISNULL(RevenueAddOns,0)) AddOnTotal,
SUM(ISNULL(RevenueBaseRate,0)) Base,
SUM(ISNULL(RevenueBeyond,0)) Beyond,
SUM(ISNULL(RevenueTechnology,0)) Other,
SUM(ISNULL(RevenueFSC,0)) As FSC,
SUM(ISNULL(oa.Transportation,0)) Transportation,
SUM(ISNULL(RevenueAddOns,0)) - SUM(ISNULL(oa.Transportation,0)) Accessorials,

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
sum(isnull(oacc5.aca,0)) Others,


STUFF((SELECT REPLICATE(STUFF(sk.Sku, 1, 0, ', '), sk.Quantity)
FROM dbo.tagnet_AppointmentSPN_PartnerFreightItems sk
WHERE sk.PartnerPrimaryOrderID = ord.partnerprimaryorderid
FOR xml PATH ('')), 1, 1, '') Skus,
substring(mi.note,1,(len(mi.note)-3)) as [Total Miles],
cops.CustomerNumber,
cops.CustomerName,
cops.PUName,
cops.DLName,
GeoZ.Zone,
GeoZ.Distance [Delivery Miles],
ard.CurrentBalance [Balance],
CASE WHEN CAST(cops.HIInvoiceDate as date) >= CAST((GETDATE()-30) as date) THEN ard.CurrentBalance ELSE 0 END [Current],
CASE WHEN CAST(cops.HIInvoiceDate as date) < CAST((GETDATE()-30) as date) AND CAST(cops.HIInvoiceDate as date) >= CAST((GETDATE()-60) as date) THEN ard.CurrentBalance ELSE 0 END [31 to 60],
CASE WHEN CAST(cops.HIInvoiceDate as date) < CAST((GETDATE()-60) as date) AND CAST(cops.HIInvoiceDate as date) >= CAST((GETDATE()-90) as date) THEN ard.CurrentBalance ELSE 0 END [61 to 90],
CASE WHEN CAST(cops.HIInvoiceDate as date) < CAST((GETDATE()-90) as date) AND CAST(cops.HIInvoiceDate as date) >= CAST((GETDATE()-120) as date) THEN ard.CurrentBalance ELSE 0 END [91 to 120],
CASE WHEN CAST(cops.HIInvoiceDate as date) < CAST((GETDATE()-120) as date) THEN ard.CurrentBalance ELSE 0 END [Over 120]

,(case when 
ROW_NUMBER() over(partition by poh.PartnerPrimaryOrderID order by cops.HIInvoiceDate) = 1 then 0 else 1 END) Is_secondary


FROM dbo.tagnet_COPS_OrderFile cops

LEFT JOIN dbo.tagnet_AppointmentSPN_JobRecID2COPSControlNumber jrc
ON cops.ControlNumber = jrc.COPSControlNumber AND cops.CompanyNumber = jrc.COPSCompanyNumber

LEFT JOIN tagnet_AppointmentSPN_orders ord
ON jrc.JobRecID = ord.JobRecID

LEFT JOIN (SELECT b.JobRecID,
SUM(a.AccessorialRevenueAmount) Transportation
FROM tagnet_AppointmentSPN_OrderAccessorials a
INNER JOIN tagnet_AppointmentSPN_Orders b on b.JobRecID = a.JobRecID
WHERE  a.AccessorialCode = 'Transportation'
GROUP BY b.JobRecID
) oa on oa.JobRecID = ord.jobrecid

LEFT JOIN tagnet_AppointmentSPN_PartnerOrderHeaders poh
ON ord.PartnerPrimaryOrderID = poh.PartnerPrimaryOrderID

INNER JOIN dbo.tagnet_COPS_ARSummaryData ard
ON ard.ControlOrInvoiceNumber = cops.ControlNumber

LEFT JOIN (SELECT ControlNumber, HIInvoiceNo, HIInvoiceDate,
SUM(RateAmount10) rate10,
SUM(RateAmount01+RateAmount02+RateAmount03+RateAmount04+
RateAmount05+RateAmount06+RateAmount07+RateAmount08+RateAmount09
+RateAmount10+RateAmount11) TotalCharges
FROM dbo.tagnet_COPS_OrderFile
WHERE StatusCode = 'H'
GROUP BY
ControlNumber,
HIInvoiceNo,
HIInvoiceDate) cops2 ON
cops2.ControlNumber = cops.ControlNumber

LEFT JOIN dbo.tagnet_AppointmentSPN_Partners par on
par.PartnerID = poh.partnerID

LEFT JOIN (SELECT
partnerprimaryorderid,
SUM(QuantityOnboarded) QuantityOnboarded,
SUM(Weight) Weight,
SUM(Qbft) Qbft
FROM tagnet_AppointmentSPN_PartnerFreightItems
GROUP BY partnerprimaryorderid
) pfi on
pfi.PartnerPrimaryOrderID = poh.PartnerPrimaryOrderID

LEFT JOIN (SELECT PartnerPrimaryOrderID, MAX(DLActualArrive) maxdl
FROM tagnet_AppointmentSPN_Orders
WHERE jobtype = 'delivery'
GROUP BY PartnerPrimaryOrderID) dl ON
dl.partnerprimaryorderid = poh.partnerprimaryorderid

LEFT JOIN (SELECT PartnerPrimaryOrderID, MIN(MovementDate) minob
FROM tagnet_AppointmentSPN_OrderMovementEvents ome
JOIN tagnet_AppointmentSPN_Orders o ON o.JobRecID = ome.JobRecID
--WHERE MovementCode = 'SetOnboardScan'
GROUP BY PartnerPrimaryOrderID
) onb on onb.PartnerPrimaryOrderID = ord.PartnerPrimaryOrderID

LEFT JOIN (SELECT partnerprimaryorderid,
AddressType,
Name,
City,
State,
Zipcode
FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints
WHERE Addresstype = 'UL'
) UL on ord.PartnerPrimaryOrderID = UL.PartnerPrimaryOrderID

LEFT JOIN (SELECT partnerprimaryorderid,
AddressType,
Name,
City,
State,
Zipcode
FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints
WHERE Addresstype = 'LD'
) LD on ord.PartnerPrimaryOrderID = LD.PartnerPrimaryOrderID

OUTER APPLY (SELECT TOP 1 a.PartnerPrimaryOrderID, a.ServiceLevel, DLName, a.OrderStatus, a.totalweight, DLZipcode, PUZipcode, PartnerID
FROM dbo.tagnet_appointmentSPN_Orders a
WHERE a.Jobtype = 'delivery'
AND ord.PartnerPrimaryOrderID = a.PartnerPrimaryOrderID
and OrderState not in(10,50,62,82)
ORDER BY a.DLActualArrive DESC) LastDL

outer apply (select top 1 Zone, distance, PartnerID
FROM dbo.tagnet_Geo_Zipcode2Zone as GeoZ
where GeoZ.PartnerID = ord.PartnerID
and GeoZ.Destination_Zipcode = lastDL.DLZipcode
and GeoZ.Origin_Zipcode = lastDL.PUZipcode
) as GeoZ

OUTER APPLY (SELECT TOP 1 pon.partnerprimaryorderid, pon.note
FROM tagnet_AppointmentSPN_PartnerOrderNotes pon
WHERE notecode = 'Distance'
AND ord.PartnerPrimaryOrderID = pon.PartnerPrimaryOrderID
) mi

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
 
      outer apply (select sum(AccessorialRevenueAmount*accessorialqty) aca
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

      outer apply (select sum(AccessorialRevenueAmount) aca
     from dbo.tagnet_AppointmentSPN_OrderAccessorials oacc
     where oacc.JobRecID = ord.JobRecID
    -- AND ord.jobtype = 'Delivery'
     and AccessorialCode not in  ('Disposal', 'DIM Reweigh','Attempt','Additional Labor', 'Transportation', 'Transportation Surcharge', 'Packaging', 'Mattress Disposal', 'Redelivery', 'Small Truck', 'Stairs', 'Storage', 'Time Stop', 'Time on site')) oacc5


WHERE cops.StatusCode = 'H'
AND cops.CustomerNumber in ('30145', '30187')
AND ard.CurrentBalance IS NOT NULL
and cops.CompanyNumber = '6'

GROUP BY
cops.CustomerNumber,
cops.CustomerName,
par.PartnerName,
poh.PartnerPrimaryOrderID,
cops.ControlNumber,
DateAdded,
poh.Reference1,
cops.Reference,
cops.ServiceType,
cops.DLActualDate,
cops.PUName,
cops.DLName,
cops2.Rate10,
par.PartnerID,
cops2.TotalCharges,
ard.CurrentBalance,
poh.Reference2,
poh.ServiceLevel,
poh.BillingControlNumber,
cops.HIInvoiceNo,
cops.HIInvoiceDate,
pfi.QuantityOnboarded,
pfi.Weight,
pfi.Qbft,
ul.city,
ul.state,
ul.zipcode,
ord.PartnerPrimaryOrderID,
onb.minob,
GeoZ.Zone,
GeoZ.Distance,
mi.note,
ld.city,
ld.State,
ld.zipcode
'''

# Files
filename = 'ConrestoneInv'
csvfile = 'E:\\Python code\\files\\'+filename+'.csv'
excelfile = 'E:\\Python code\\files\\'+filename+'.xlsx'
#Date Variables

today = datetime.today()
yesterday = today - timedelta(days=1)
eightdaysago = yesterday - timedelta(days=15)

# Convert to datetime for proper comparison
yesterday = datetime.combine(yesterday.date(), datetime.min.time())
eightdaysago = datetime.combine(eightdaysago.date(), datetime.min.time())

# Email Info
smtp = 'smtp-relay.example.com'
port = 25
fromaddr = 'user_b3a797@example.com'
recipients = ['user_17a4fe@example.com','user_7a43fb@example.com','user_a52119@example.com','user_2f1115@example.com']
#recipients = ['user_408400@example.com']
subject = "Customer Invoice Statement " + today.strftime('%m/%d/%y')
tabname = "InvoiceStatement"
body = "Hello,\n\n Attached is the FragilePak Invoicing Statement.\n\n Thank you!"
attachmentname = subject+'.xlsx'

class TagnetData:
	def __init__(self, server, database, username, password, sql):
		self.server = server
		self.database = database
		self.username = username
		self.password = password
		self.sql = sql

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
		workbook  = xlsxwriter.Workbook(self.excelfile)
		workbook.close()
		writer = pd.ExcelWriter(self.excelfile, engine='xlsxwriter', datetime_format='mm/dd/yyyy hh:mm:ss', date_format='mm/dd/yyyy')
		workbook = writer.book
		format1 = workbook.add_format({'num_format': '0.00', 'bold': False})
		format2 = workbook.add_format({'num_format': 'mm/dd/yyyy'})
		format3 = workbook.add_format({'num_format': '#,##0', 'bold': True, 'align': 'center', 'border':False})
		format4 = workbook.add_format({'num_format': '0', 'bold': False})
		format5 = workbook.add_format({'num_format': '$#,##0.00', 'bold': False})
		green_fill = workbook.add_format({'bg_color': '#C6EFCE', 'font_color': '#006100'})
		
		def write_and_format(df, sheet_name):
			df.to_excel(writer, sheet_name=sheet_name, index=False, header=False, startrow=1)
			worksheet = writer.sheets[sheet_name]
			for col_num, value in enumerate(df.columns.values):
				worksheet.write(0, col_num, value, format3)
			worksheet.set_column('A:S', 14)
			worksheet.set_column('U:W', 12.5, format1)
			worksheet.set_column('X:CA', 12.5, format5)
			
			if 'Is_secondary' in df.columns:
				row_col_index = df.columns.get_loc('Is_secondary')
				row_col_letter = xlsxwriter.utility.xl_col_to_name(row_col_index)
				num_rows = len(df)
				last_col_letter = xlsxwriter.utility.xl_col_to_name(len(df.columns)-1)
				worksheet.conditional_format(
                    f'A2:{last_col_letter}{num_rows+1}',
                    {
                        'type':     'formula',
                        'criteria': f'=${row_col_letter}2=1',
                        'format':   green_fill
                    }
                )
				
		df2 = pd.read_csv(self.csvfile, encoding='utf-8')
		df2['InvoiceDate'] = pd.to_datetime(df2['InvoiceDate'])
		df2 = df2[(df2['InvoiceDate'] >= eightdaysago) & (df2['InvoiceDate'] <= yesterday)]
		write_and_format(df2, "Past 7 Days")
		df = pd.read_csv(self.csvfile, encoding='utf-8')
		write_and_format(df, tabname)
		writer.close()


def Main():
	x = TagnetData(tagserver, tagdatabase, tagusername, tagpassword, sql)
	x.StoredProcedure2Csv()

	y = XlsxWriter(csvfile, excelfile)
	y.Excel()

	z = Email(smtp, port, fromaddr , recipients , subject , body , attachmentname)
	z.Email_data()

Main()