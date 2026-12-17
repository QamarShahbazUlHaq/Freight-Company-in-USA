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

# Testing
marker = "Building"
print(marker)


# Tagnet
tagserver = 'masked-server.example.local' 
tagdatabase = 'tagnet'
tagusername = 'masked_user'
tagpassword = '********'

lvtagserver = 'masked-server.example.local' 
lvtagdatabase = 'tagnet_reporting'
lvtagusername = 'masked_user'
lvtagpassword = '********'

# SQL Variables
sqlprocedure = "tagnet_SPNReporting_PerfectPartnerReport"

sqlname = "DeliveriesYesterday"

sql = '''


SELECT
c.JobControlNumber,
c.PartnerPrimaryOrderID,
CASE WHEN sp.MasterSPCode is NULL OR sp.MasterSPCode ='' THEN c.ServiceProviderID ELSE sp.MasterSPCode END [MasterFC],
c.ServiceProviderID [FC],
a.DriverUsername,
a.Route,
zone.Zone,
c.PUZipcode,
c.DLZipcode,
a.EventDate,
c.DLActualArrive [POD],
c.ServiceLevel,
c.JobType,
c.OrderStatus,
AVG((CASE WHEN (d.eDEMANDResponse IS NULL AND e.JobRecID IS NULL)  THEN 0  else 1 end)) as 'eDemand',
AVG((CASE WHEN f.JobRecID IS NULL  THEN 0  else 1 end)) as 'OutForDeliveryScan',
AVG((CASE WHEN g.JobRecID IS NULL  THEN 0  else 1 end)) as 'DeliveryScan',
Items,
Wgt,
Cbft

FROM [dbo].tagnet_AppointmentDispatchSPN_DailyResources a

INNER JOIN [dbo].tagnet_AppointmentDispatchSPN_Job2Resource b
ON a.ResourceID = b.ResourceID

INNER JOIN [dbo].tagnet_AppointmentSPN_Orders c
ON b.JobRecID = c.JobRecID

LEFT JOIN [dbo].tagnet_AppointmentSPN_ServiceProviders sp
ON c.ServiceProviderID = sp.ServiceProviderID

LEFT JOIN (SELECT PartnerPrimaryOrderID, SUM(QuantityOnboarded) Items, SUM(Weight) Wgt, SUM(qbft) Cbft
FROM [dbo].tagnet_AppointmentSPN_PartnerFreightItems
GROUP BY PartnerPrimaryOrderID
) pfi
ON pfi.PartnerPrimaryOrderID = c.PartnerPrimaryOrderID

LEFT OUTER JOIN [dbo].tagnet_AppointmentSPN_eDEMANDResponses d
ON b.JobRecID = d.JobRecID

OUTER APPLY( SELECT top 1 *
FROM [dbo].tagnet_AppointmentSPN_eDEMANDSurveys x
WHERE x.JobRecID = b.JobRecID
) e

OUTER APPLY (SELECT top 1 ome.JobRecID
FROM [dbo].tagnet_AppointmentSPN_OrderMovementEvents ome
JOIN tagnet_AppointmentSPN_Orders ord ON ord.JobRecID = ome.JobRecID
WHERE ord.PartnerPrimaryOrderID = c.PartnerPrimaryOrderID
AND ome.MovementCode = 'OutForDelivery'
) f

OUTER APPLY (SELECT top 1 ome2.JobRecID
FROM [dbo].tagnet_AppointmentSPN_OrderMovementEvents ome2
JOIN tagnet_AppointmentSPN_Orders ord ON ord.JobRecID = ome2.JobRecID
WHERE ord.PartnerPrimaryOrderID = c.PartnerPrimaryOrderID
AND ome2.MovementCode = 'DELIVERED'
) g


OUTER APPLY (SELECT TOP 1 Geo.Zone
FROM [dbo].tagnet_Geo_Zipcode2Zone Geo
WHERE  Geo.Destination_Zipcode = c.DLZipcode
AND Geo.Origin_Zipcode = c.PUZipcode
AND Geo.PartnerID = 2
) zone



WHERE


c.OrderState != 10
AND c.JobType in ('DELIVERY', 'pickup')  
and EventDate >= cast(getdate()-1 as date)
and EventDate < cast(getdate() as date)
--and c.ServiceLevel != 'will call'

GROUP BY
c.JobControlNumber,
c.PartnerPrimaryOrderID,
sp.MasterSPCode,
c.ServiceProviderID,
a.DriverUsername,
a.[Route],
zone.[Zone],
c.PUZipcode,
c.DLZipcode,
a.EventDate,
c.DLActualArrive,
c.ServiceLevel,
c.JobType,
c.OrderStatus,
Items,
Wgt,
Cbft


'''

sqlname2 = "SolvedPPR"

sql2 = '''



DECLARE @Today Datetime
SELECT  @Today = GETDATE();

SELECT
[ServiceProviderID] as [FC],
CASE
--WHEN [OrderStatus] IS NULL THEN 'Blank'
WHEN LEFT([OrderStatus], 6) = 'Load R' THEN 'Load Required'
WHEN LEFT([OrderStatus], 11) = 'Resources N' THEN 'Resources Needed'
ELSE [OrderStatus]
END [OrderStatus],

COUNT(PartnerPrimaryOrderID) [Solved Yesterday]
  FROM [tagnet_reporting].[dbo].[tagnet_reporting_PerfectPartner] PPR

  WHERE CAST(AddedToTable as date) >= CAST(@Today-1 as date)
  AND NOT EXISTS (SELECT TOP 1 *
FROM [tagnet_reporting].[dbo].[tagnet_reporting_PerfectPartner] PPR2
WHERE CAST(AddedToTable as date) >= CAST(@Today as date)
AND PPR.[OrderStatus] = PPR2.[OrderStatus]
AND PPR.[PartnerPrimaryOrderID] = PPR2.[PartnerPrimaryOrderID]
AND PPR.[ServiceProviderID] = PPR2.[ServiceProviderID]
--AND PPR.[AddedToTable] = PPR2.[AddedToTable]
)

and exists(SELECT TOP 1 *
FROM [tagnet_reporting].[dbo].[tagnet_reporting_PerfectPartner] PPR2
WHERE CAST(AddedToTable as date) >= CAST(@Today-1 as date)
and CAST(AddedToTable as date) < CAST(@Today as date)

AND PPR.[OrderStatus] = PPR2.[OrderStatus]
AND PPR.[PartnerPrimaryOrderID] = PPR2.[PartnerPrimaryOrderID]
AND PPR.[ServiceProviderID] = PPR2.[ServiceProviderID])
and [ServiceProviderID] not in ('CO200','FL200','GA200','IL200','IN200','MD200','MO200','NC200','NJ200','OH200','TX200','UT200','WA200', 'CA099', 'GA099', 'IN099', 'PA099', 'TX099', 'UT001', 'WA001','CA032', 'NC014', 'MT002', 'MT006', 'AZ007', 'MI013', 'IL010')


GROUP BY [ServiceProviderID],[OrderStatus]

order by [ServiceProviderID] asc




'''

# Files
csvfile = 'E:\\Python code\\files\\'+sqlprocedure+'.csv'
excelfile = 'E:\\Python code\\files\\'+sqlprocedure+'.xlsx'

csvfile2 = 'E:\\Python code\\files\\'+sqlname+'.csv'
#excelfile2 = 'E:\\Python code\\files\\'+sqlname+'.xlsx'

csvfile3 = 'E:\\Python code\\files\\'+sqlname2+'.csv'
#excelfile3 = 'E:\\Python code\\files\\'+sqlprocedure+'.xlsx'
#Date Variables 
today = date.today()
yesterday = today + timedelta(days = -1)


# Email Info
smtp = 'smtp-relay.example.com'
port = 25
username = 'masked_user'
fromaddr = username
password = '********'
#recipients = ['user_17a4fe@example.com']
recipients = ['user_17a4fe@example.com','user_284041@example.com','user_dc3ab7@example.com','user_1b84ec@example.com','user_cb6fb8@example.com','user_cbe3e4@example.com', 'user_d548e1@example.com','user_20d835@example.com', 'user_156395@example.com','user_aa9f3d@example.com', 'user_17a4fe@example.com']
#recipients=['user_408400@example.com']
subject = "Perfect Partner Report " + today.strftime('%m/%d/%y')
#subject = "Perfect Partner Report " + '08/25/21'
body = ""
attachmentname = subject+'.xlsx'


class TagnetData:
	def __init__(self, server, database, username, password, sqlprocedure):
		self.server = server
		self.database = database
		self.username = username
		self.password = password
		self.sqlprocedure = sqlprocedure

	def StoredProcedure2Csv(self):
		marker = "exec sproc"
		print(marker)
		cnxn = pyodbc.connect('DRIVER={ODBC Driver 17 for SQL Server};SERVER=' +
			self.server + ';DATABASE=' + self.database + ';UID=' + self.username + ';PWD=' + self.password)
		cursor = cnxn.cursor()
		cursor.execute("{CALL "+ self.sqlprocedure+"}") 
		columns = [column[0] for column in cursor.description]
		rows = cursor.fetchall()
		cursor.close()

		my_file = open(csvfile, 'wb')
		wr = csv.writer(my_file, dialect='excel')
		wr.writerow(columns)

		if not rows:
			#sys.exit()
			print('No Solved Yesterday')
		else:
			for row in rows:
				wr.writerow(row)

		return csvfile

		marker = "sproc saved"
		print(marker)


def Sql2Csv(sql, server, database, username, password, csvfile):
		marker = "exec sql"
		print(marker)

		cnxn = pyodbc.connect('DRIVER={ODBC Driver 17 for SQL Server};SERVER=' +
			server + ';DATABASE=' + database + ';UID=' + username + ';PWD=' + password)
		cursor = cnxn.cursor()
		cursor.execute(sql) 
		columns = [column[0] for column in cursor.description]
		rows = cursor.fetchall()
		cursor.close()

		my_file = open(csvfile, 'wb')
		wr = csv.writer(my_file, dialect='excel')
		wr.writerow(columns)

		if not rows:
			#sys.exit()
			print('No solved yesterday')
		else:
			for row in rows:
				wr.writerow(row)

		return csvfile

		marker = "sql saved"
		print(marker)

class Email:
	def __init__(self, smtp, port, username, password, fromaddr , recipients , subject , body , attachmentname):
		self.smtp = smtp
		self.port = port
		self.username = username
		self.password = password
		self.fromaddr = fromaddr
		self.recipients = recipients
		self.subject = subject
		self.body = body
		self.attachmentname = attachmentname


	def Email_data(self):
			marker = "building email"
			print(marker)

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
			#server.starttls()
			#server.login(fromaddr, password)
			text = msg.as_string()
			server.sendmail(fromaddr, recipients, text)
			server.quit()

class XlsxWriter:

	def __init__(self, csvfile, excelfile):
		self.csvfile = csvfile
		self.excelfile = excelfile

	def Excel(self):
		marker = "create excel"
		print(marker)
		workbook  = xlsxwriter.Workbook(excelfile)
		workbook.close()
		dummy = pd.DataFrame()
		writer = pd.ExcelWriter(excelfile, engine='xlsxwriter', datetime_format='mm/dd/yyyy hh:mm:ss', date_format='mm/dd/yyyy')
		workbook = writer.book

		format1 = workbook.add_format({'num_format': '0.00', 'bold': False})
		format2 = workbook.add_format({'num_format': 'mm/dd/yyyy'})
		format3 = workbook.add_format({'num_format': '#,##0', 'bold': True, 'align': 'center', 'border':False})
		format4 = workbook.add_format({'num_format': '#,##0', 'bold': False})
		format5 = workbook.add_format({'num_format': '$#,##0.00', 'bold': False})
		format6 = workbook.add_format({'num_format': '0.00%'})
		format7 = workbook.add_format({'bg_color': '#f24e30' , 'bold': True})

		df = pd.read_csv(csvfile, encoding='utf-8')

		df = df.rename(columns ={'ServiceProviderID': 'FC'})

		df2 = df[['FC','OrderStatus','NumberOfDays','JobType']].copy()

		dfsolved = pd.read_csv(csvfile3, encoding='utf-8')
		#solvedcount = dfsolved[['Solved Yesterday']].sum().astype(str).astype(int) RAISED ERROR



		

		df2['left'] = df2['OrderStatus'].str[:16]
		df2['Resources Needed'] = df2['left'].isin(['Resources Needed'])
		df2['Resources Needed'] = df2['Resources Needed'].replace({True: 1, False: 0})

		df2['PODS Needed'] = df2['OrderStatus'].isin(['PODS Needed'])
		df2['PODS Needed'] = df2['PODS Needed'].replace({True: 1, False: 0})

		df2['Delivery Date Scheduled'] = df2['OrderStatus'].isin(['Delivery Date Scheduled'])
		df2['Delivery Date Scheduled'] = df2['Delivery Date Scheduled'].replace({True: 1, False: 0})

		df2['Dock Search'] = df2['OrderStatus'].isin(['Dock Search'])
		df2['Dock Search'] = df2['Dock Search'].replace({True: 1, False: 0})

		df2['Ready For Delivery'] = df2['OrderStatus'].isin(['Ready For Delivery'])
		df2['Ready For Delivery'] = df2['Ready For Delivery'].replace({True: 1, False: 0})

		df2['Overage & Shortage'] = df2['OrderStatus'].isin(['Overage & Shortage'])
		df2['Overage & Shortage'] = df2['Overage & Shortage'].replace({True: 1, False: 0})

		df2['Photos Needed - PR'] = df2['OrderStatus'].isin(['Photos Needed - Packaged Return'])
		df2['Photos Needed - PR'] = df2['Photos Needed - PR'].replace({True: 1, False: 0})

		df2['Photos Needed'] = df2['OrderStatus'].isin(['Photos Needed'])
		df2['Photos Needed'] = df2['Photos Needed'].replace({True: 1, False: 0})

		df2['Returns Needing Onboard'] = df2['OrderStatus'].isin(['Returns Needing Onboard'])
		df2['Returns Needing Onboard'] = df2['Returns Needing Onboard'].replace({True: 1, False: 0})

		df2['Unload Required'] = df2['OrderStatus'].isin(['Unload Required'])
		df2['Unload Required'] = df2['Unload Required'].replace({True: 1, False: 0})

		df2['Deluxing Required'] = df2['OrderStatus'].isin(['Deluxing Required'])
		df2['Deluxing Required'] = df2['Deluxing Required'].replace({True: 1, False: 0})

		#df2['Load Required'] = df2['OrderStatus'].isin(['Load Required'])
		#df2['Load Required'] = df2['Load Required'].replace({True: 1, False: 0})

		df2['left2'] = df2['OrderStatus'].str[:13]
		df2['Load Required'] = df2['left2'].isin(['Load Required'])
		df2['Load Required'] = df2['Load Required'].replace({True: 1, False: 0})

		df2['Onboard Required'] = df2['OrderStatus'].isin(['Onboard Required'])
		df2['Onboard Required'] = df2['Onboard Required'].replace({True: 1, False: 0})

		df2['Onboard Required w BOL'] = df2['OrderStatus'].isin(['Onboard Required w BOL'])
		df2['Onboard Required w BOL'] = df2['Onboard Required w BOL'].replace({True: 1, False: 0})



		df2['Count'] = df2['OrderStatus'].isin(['NULL'])
		df2['Count'] = df2['Count'].replace({True: 1, False: 1})

		df2['Avgerage Days'] = df2['NumberOfDays']

		pivotsummary = pd.pivot_table(df2,
			index='FC',
			values=[
			'Avgerage Days',
			'Count',
			'Resources Needed',
			'PODS Needed',
			'Delivery Date Scheduled',
			'Dock Search',
			'Ready For Delivery',
			'Overage & Shortage',
			'Photos Needed - PR',
			'Photos Needed',
			'Returns Needing Onboard',
			'Unload Required',
			'Deluxing Required',
			'Onboard Required',
			'Onboard Required w BOL',
			'Load Required'],
			aggfunc={
			'Avgerage Days':np.mean,
			'Count': 'count',
			#'ServiceProviderID':np.sum,
			'Resources Needed':np.sum,
			'PODS Needed':np.sum,
			'Delivery Date Scheduled':np.sum,
			'Dock Search':np.sum,
			'Ready For Delivery':np.sum,
			'Overage & Shortage':np.sum,
			'Photos Needed - PR':np.sum,
			'Photos Needed':np.sum,
			'Returns Needing Onboard':np.sum,
			'Unload Required':np.sum,
			'Deluxing Required':np.sum,
			'Onboard Required':np.sum,
			'Onboard Required w BOL':np.sum,
			'Load Required':np.sum},
			margins= True,
			dropna=False,
			margins_name= 'Total'
			)

		pivotsummary.to_excel(writer, sheet_name="Summary", index=False, header=False, startrow=2, startcol=1)
		worksheet1 = writer.sheets["Summary"]
		for col_num, value in enumerate(pivotsummary.columns.values):
			worksheet1.write(1, col_num + 1, value, format3)
		for row_num, value in enumerate(pivotsummary.index):
			worksheet1.write(row_num + 2,0, value, format3)
		
		worksheet1.write(0,0, "Perfect Partner")
		worksheet1.set_column('B:B', 14, format3)
		worksheet1.set_column('D:D',23)
		worksheet1.set_column('E:E',17)
		worksheet1.set_column('F:F',11)
		worksheet1.set_column('G:G',13)
		worksheet1.set_column('H:H',17)
		worksheet1.set_column('I:I',21)
		worksheet1.set_column('J:J',19)
		worksheet1.set_column('K:K',13)
		worksheet1.set_column('L:L',14)
		worksheet1.set_column('M:M',19)
		worksheet1.set_column('N:N',17)
		worksheet1.set_column('O:O',18)
		worksheet1.set_column('P:P',24)
		worksheet1.set_column('Q:Q',16)
		worksheet1.freeze_panes(2, 1)



		#worksheetse = workbook.add_worksheet('YesterdaysCounts')
		df.to_excel(writer, sheet_name="PPRData", index=False, header=False, startrow=1)

		#Excel Formatting
		worksheet = writer.sheets["PPRData"]
		for col_num, value in enumerate(df.columns.values):
			worksheet.write(0, col_num, value, format3)
			df = df.rename(columns ={'ServiceProviderID': 'FC'})
		#worksheet.set_column('A:S', 14)
		#worksheet.set_column('U:AA', 12.5, format5)
		#worksheet.set_column('V:X', 12.5)
		worksheet.set_column('A:A',25)
		worksheet.set_column('B:B',40)
		worksheet.set_column('C:C',12)
		worksheet.set_column('D:D',16)
		worksheet.set_column('E:E',42)
		worksheet.set_column('F:F',25)
		worksheet.set_column('G:G',10)
		worksheet.set_column('H:H',14)
		worksheet.set_column('I:I',9)

		dfsolved.to_excel(writer, sheet_name="SolvedPPR", index=False, header=False, startrow=1)


		

		#print(solvedcount)

		pprtotalcount = df[['FC']].count().astype(str).astype(int)

		#print(pprtotalcount)

		#solvedyesterdayVScurrent = solvedcount.sum()/pprtotalcount.sum()
		#print(solvedyesterdayVScurrent)


		


		dfdeliveries = pd.read_csv(csvfile2, encoding='utf-8')

		dfdeliveries.to_excel(writer, sheet_name="DeliveryData", index=False, header=False, startrow=1)

		#Excel Formatting
		worksheetd = writer.sheets["DeliveryData"]
		for col_num, value in enumerate(dfdeliveries.columns.values):
			worksheetd.write(0, col_num, value, format3)
		#worksheet.set_column('A:S', 14)
		#worksheet.set_column('U:AA', 12.5, format5)
		#worksheet.set_column('V:X', 12.5)
		worksheetd.set_column('A:A',17)
		worksheetd.set_column('B:B',17)
		worksheetd.set_column('C:C',9)
		worksheetd.set_column('D:D',9)
		worksheetd.set_column('E:E',16)
		worksheetd.set_column('F:F',16)
		worksheetd.set_column('G:G',5)
		worksheetd.set_column('H:H',10)
		worksheetd.set_column('I:I',9)
		worksheetd.set_column('J:J',17)
		worksheetd.set_column('K:K',17)
		worksheetd.set_column('L:L',20)
		worksheetd.set_column('M:M',9)
		worksheetd.set_column('N:N',22)
		worksheetd.set_column('O:O',19)
		worksheetd.set_column('P:P',19)
		worksheetd.set_column('Q:Q',19)
		worksheetd.set_column('R:R',6)
		worksheetd.set_column('S:S',6)
		worksheetd.set_column('T:T',6)
		

		#dfdeliveriessum = dfdeliveries
		#dfdeliveriessum = dfdeliveriessum.rename(columns ={'PartnerPrimaryOrderID': 'Delivery Count'})
		#dfdeliveriessum = dfdeliveriessum[dfdeliveriessum['Delivery Count'].isin(['null'])==False]
		#deliverycount = dfdeliveriessum[['Delivery Count']].count().astype(str).astype(int)
		#print(deliverycount)

		#print(dfdeliveriessum)

		#edemandcount = dfdeliveriessum[['eDemand']].sum().astype(str).astype(int)
		#print(edemandcount)

		#outfordeliverycount = dfdeliveriessum[['OutForDeliveryScan']].sum().astype(str).astype(int)
		#print(outfordeliverycount)

		#deliveryscancount = dfdeliveriessum[['DeliveryScan']].sum().astype(str).astype(int)
		#print(deliveryscancount.sum())

		#edemandpercent = edemandcount.sum()/deliverycount.sum()
		#print(edemandpercent)

		#outfordeliverypercent = outfordeliverycount.sum()/deliverycount.sum()
		#print(outfordeliverypercent)

		#deliveryscanpercent = deliveryscancount.sum()/deliverycount.sum()
		#print(deliveryscanpercent)




		#Excel Formatting
		
		dfsolved = dfsolved.rename(columns ={'ServiceProviderID': 'FC'})
		#dfsolved.to_excel(writer, sheet_name = 'SolvedPPR')
		dfsolved.to_excel(writer, sheet_name="SolvedPPR", index=False, header=False, startrow=1)
		worksheets = writer.sheets["SolvedPPR"]
		for col_num, value in enumerate(dfsolved.columns.values):
			worksheets.write(0, col_num, value, format3)
			
		
		
		#worksheet.set_column('A:S', 14)
		#worksheet.set_column('U:AA', 12.5, format5)
		#worksheet.set_column('V:X', 12.5)
		worksheets.set_column('A:A',16)
		worksheets.set_column('B:B',31)
		worksheets.set_column('C:C',16)

		
		

		
		#worksheetse = writer.sheets["YesterdaysCounts"]
		#worksheetse.write(0,0,'Yesterdays Statistics', format7)
		#worksheetse.write(1,0,'Delivery Count')
		#worksheetse.write(2,0,'eDemand Count')
		#worksheetse.write(3,0,'Out For Delivery Scan Count')
		#worksheetse.write(4,0,'Delivery Scan Count')
		#worksheetse.write(6,0,'eDemand Percentage')
		#worksheetse.write(7,0,'Out for Delivery Percentage')
		#worksheetse.write(8,0,'Delivery Scan Percentage')
		#worksheetse.write(10,0,'Todays PPR Count')
		#worksheetse.write(11,0,'Yesterdays Solved Count')
		#worksheetse.write(12,0,'Solved to Current Percentage')
		#worksheetse.write(0,1, yesterday.strftime('%m/%d/%y'), format7)
		#worksheetse.write(1,1, deliverycount.sum(), format4)
		#worksheetse.write(2,1, edemandcount.sum(), format4)
		#worksheetse.write(3,1, outfordeliverycount.sum(), format4)
		#worksheetse.write(4,1, deliveryscancount.sum(), format4)
		#worksheetse.write(6,1, edemandpercent, format6)
		#worksheetse.write(7,1, outfordeliverypercent, format6)
		#worksheetse.write(8,1, deliveryscanpercent, format6)
		#worksheetse.write(10,1, pprtotalcount.sum(), format4)
		#worksheetse.write(11,1, solvedcount.sum(), format4)
		#worksheetse.write(12,1, solvedyesterdayVScurrent, format6)

		#worksheetse.set_column('A:A',28)
		#worksheetse.set_column('B:B',11)


		#dummy.to_excel(writer, sheet_name = 'Summary')
		#dummy.to_excel(writer, sheet_name = 'YesterdaysCounts')
		#dummy.to_excel(writer, sheet_name = 'PPRData')
		#dummy.to_excel(writer, sheet_name = 'SolvedPPR')
		#dummy.to_excel(writer, sheet_name = 'DeliveryData')

		#pivotsummary.to_excel(writer, sheet_name = 'Summary')
		#YesterdaysCounts.to_excel(writer, sheet_name = 'YesterdaysCounts')
		#df.to_excel(writer, sheet_name = 'PPRData')

		#dfdeliveriessum.to_excel(writer, sheet_name = 'DeliveryData')


		writer.save()
		#print(pivotsummary)
		marker = "complete excel"
		print(marker)

def Main():
	x = TagnetData(tagserver, tagdatabase, tagusername, tagpassword, sqlprocedure)
	x.StoredProcedure2Csv()

	Sql2Csv(sql, tagserver, tagdatabase, tagusername, tagpassword, csvfile2)

	Sql2Csv(sql2, lvtagserver, lvtagdatabase, lvtagusername, lvtagpassword, csvfile3)
	

	y = XlsxWriter(csvfile, excelfile)
	y.Excel()

	z = Email(smtp, port, username, password, fromaddr , recipients , subject , body , attachmentname)
	z.Email_data()

Main()