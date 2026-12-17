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


summaryname = ('Target Tracking Report '+ date.today().strftime('%Y%m%d'))
name = ('TargetDailyTrackingReport_' + date.today().strftime('%Y%m%d'))
server = 'masked-server.example.local' 
database = 'tagnet' 
username = 'masked_user' 
password = '********'
sql = '''
 
select 
--Tracking
headers.PartnerPrimaryOrderID AS [Tracking],
--SCAC
'PDIB' as [SCAC],
--ServiceCode
orders.ServiceLevel [ServiceCode],
--PackageRef1
headers.Reference1 [PackageRef1],
--PackageRef2
headers.Reference2 [PackageRef2],
--BillToAccountNum
partners.COPSBillingCustomer [BillToAccountNum],
--ShipFromCompany
headers.ShipperName as [ShipFromCompany],
--ShipFromName
orders.PUName as [ShipFromName],
--ShipFromAddr
orders.PUAddress1 as [ShipFromAddr],
--ShipFromCity
orders.PUCity as [ShipFromCity],
--ShipFromState
orders.PUState as [ShipFromState],
--ShipFromZip
orders.PUZipcode as [ShipFromZip],
--ShipFromCountry
'USA' as [ShipFromCountry],
--ShipToCompany
orders.DLName as [ShipToCompany],
--ShipToName
 orders.DLName AS [ShipToName],
--ShipToAddr
orders.DLAddress1 as [ShipToAddr],
--ShipToCity
 orders.DLCity AS [ShipToCity],
--ShipToState
 orders.DLState AS [ShipToState],
--ShipToZip
 orders.DLZipcode AS [ShipToZip],
--ShipToCountry
'USA' [ShipToCountry],
--ShipDate
 (CASE WHEN vp.DLActualArrive IS NULL then ob2.MovementDate ELSE vp.DLActualArrive END) as [ShipDate],
--CommitmentDate
 doi.EventResourceDate as [Scheduled],
--DeliveredDate
 doi.DLActualArrive as [DeliveredDate],
--SignedBy
orders.DLSignature,
--WeightUOM
'lbs' [WeightUOM],
--Weight
pfi.Weight Weight,
--NumPackages
pfi.QuantityOnboarded as [NumPackages],
--ShipmentStatusCode
(CASE
        WHEN orders.OrderState IN (14,10,22,13,82,23,53,32,50,19,83,72,44,84,45,46,47,55,48,4) THEN 'Email customer care'
    WHEN orders.OrderState IN (17,60, 12) THEN orders.OrderStatus
    WHEN orders.OrderState IN (68,16,70,79) THEN 'Claim issues'
    WHEN orders.OrderState IN (9,5,7,20,54,73) THEN 'Delivery and approved'
    WHEN orders.OrderState IN (26) THEN 'Delivery attempted'
    WHEN orders.OrderState IN (1,92) THEN
(CASE
WHEN vp.PartnerPrimaryOrderID IS NULL
THEN 'Order Acknowledged'
ELSE 'Linehaul Transit'
END)
    WHEN orders.OrderState IN (49,18,91,51,67,57,64,43,58,42,66,11,81,80,28,27,86,63,6,8,88) THEN 'Linehaul Transit'
    WHEN orders.OrderState IN (62) THEN 'N/A'
    --WHEN orders.OrderState IN (40) THEN 'foo' /*Only show whats on delivery leg*/
WHEN orders.OrderState IN (37) THEN 'Ready for Pickup at Vendor'
WHEN orders.OrderState IN (85,61,2,24,15,36,120) THEN 'Ready to schedule'
WHEN orders.OrderState IN (3,34,35,33) THEN 'Scheduled for delivery'
WHEN orders.OrderState IN (39,71) THEN 'Vendor pickup is confirmed'
WHEN orders.OrderState IN (38,87,41) THEN 'Vendor pickup is scheduled'
        ELSE 'Linehaul Transit' END) as [ShipmentStatusCode],
--ShipmentStatusReasonCode
--ScanCity
ome.spphysicalCity as [ScanCity],
--ScanState
ome.spphysicalState as [ScanState],
--ScanZip
ome.spphysicalZip [ScanZip],
--ScanCountry
'USA' [ScanCountry]

       FROM
                [dbo].[tagnet_AppointmentSPN_PartnerOrderHeaders] headers
                INNER JOIN
                [dbo].[tagnet_AppointmentSPN_Partners] partners
                ON
headers.PartnerID = partners.PartnerID
                INNER JOIN
                [dbo].[tagnet_AppointmentSPN_Orders] orders
                ON
orders.PartnerPrimaryOrderID = headers.PartnerPrimaryOrderID
                LEFT JOIN tagnet_AppointmentSPN_Orders vp
                ON
headers.PartnerPrimaryOrderID = vp.PartnerPrimaryOrderID
                    AND vp.JobType  IN ('VENDOR_PICKUP','PICKUP')
                    AND vp.OrderState NOT IN (10, 50)
                    AND vp.DLActualArrive IS NOT NULL
                LEFT JOIN tagnet_AppointmentDispatchSPN_OrderInfo doi on doi.JobRecID = orders.JobRecID
                    and doi.JobType = 'DELIVERY' AND doi.OrderState  IN (34, 3)
                    OUTER APPLY (SELECT top 1 * FROM tagnet_AppointmentSPN_OrderMovementEvents WHERE JobRecID IN (SELECT JobRecID FROM tagnet_AppointmentSPN_Orders WHERE PartnerPrimaryOrderID = headers.PartnerPrimaryOrderID AND MovementCode = 'SetOnboardScan')) ob2
    LEFT JOIN (SELECT
partnerprimaryorderid,
SUM(QuantityOnboarded) QuantityOnboarded,
SUM(Weight) Weight,
SUM(Qbft) Qbft
FROM tagnet_AppointmentSPN_PartnerFreightItems
GROUP BY partnerprimaryorderid
) pfi on pfi.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID    

outer apply (SELECT top 1
AddressType,
Name,
City,
State,
Zipcode
FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints UL
WHERE Addresstype = 'UL'
and orders.PartnerPrimaryOrderID = UL.PartnerPrimaryOrderID) UL

outer apply(
    SELECT top 1 sp.SPPhysicalCity, sp.SPPhysicalState, sp.SPPhysicalZip
        FROM dbo.tagnet_AppointmentSPN_OrderMovementEvents ome
        JOIN dbo.tagnet_appointmentSPN_Orders ord ON ome.JobRecID = ord.JobRecID
       left join dbo.tagnet_AppointmentSPN_ServiceProviders sp on sp.ServiceProviderID = ome.MovementFacilityId
       where  MovementFacilityId NOT IN('ASN', 'NC012', 'IL012', 'WA029', 'DDDC', 'WDDC', 'WCDC', 'ACKTX', 'CA043', 'CO007','LVSAC','NC011', 'NJ008', 'SCDCH', 'SCDCO','SCDDP','SCDDV','SCDPT')
       -- AND ome.MovementDate > @Cutoff
       AND ome.movementcode IN ('SetOnboardScan','SetTruckLoad','SetTruckUnload', 'OutForDelivery','DELIVERED')
       and orders.partnerprimaryorderID = ord.PartnerPrimaryOrderID

       order by 
       ome.MovementDate desc

)ome
          
            WHERE
orders.OrderState NOT IN (5, 10, 50, 9, 7, 26, 82, 73, 13, 26, 54, 16)
                AND
                orders.Jobtype IN ('DELIVERY', 'PICKUP')
                AND
                ISNULL(orders.BillingStatusCode, '') = ''

and orders.PartnerID in ('521')



group BY

headers.PartnerPrimaryOrderID,
orders.ServiceLevel,
headers.Reference1,
headers.Reference2,
headers.ShipperName,
orders.PUName,
orders.PUAddress1,
orders.PUCity,
orders.PUState,
orders.PUZipcode,
orders.DLName,
orders.DLName,
orders.DLAddress1,
orders.DLCity,
orders.DLState,
orders.DLZipcode,
doi.EventResourceDate,
doi.DLActualArrive,
pfi.Weight,
pfi.QuantityOnboarded,
ome.spphysicalCity,
ome.spphysicalState,
ome.spphysicalZip,
orders.DLActualArrive,
ob2.MovementDate,
vp.DLActualArrive,
orders.DLSignature,
orders.OrderState,
orders.OrderStatus,
vp.PartnerPrimaryOrderID,
partners.COPSBillingCustomer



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
port2 = 587
fromaddr = 'user_d01ec9@example.com'
password2 = '********'
recipients = ['user_848338@example.com', 'user_571530@example.com']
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
   # server.starttls()
   # server.login(fromaddr, password2)
    text = msg.as_string()
    server.sendmail(fromaddr, recipients, text)
    server.quit()

def main():
    StoredProcedure2Csv()
    ExcelTabs()
    email_data()

main()