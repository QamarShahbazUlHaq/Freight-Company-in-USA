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


summaryname = ('Arhaus Returns Report '+ date.today().strftime('%Y%m%d'))
name = ('ArhausReturnsReport_' + date.today().strftime('%Y%m%d'))
server = 'masked-server.example.local' 
database = 'tagnet' 
username = 'masked_user' 
password = '********'
sql = '''
 


Select
Partners.PartnerName,
Headers.ShipperName,

CASE WHEN Ref.Reference Is NULL THEN Headers.ShipperName
ELSE Ref.Reference END [Customer],
max(orders.PartnerReference1) [Reference1],
Orders.PartnerPrimaryOrderID,
--pap.City,
--orders.ServiceProviderID,
ld.City,
ld.Zipcode,
--movement.MovementCode as [Last Scan],
--movement.MovementDate [Last Scan Date],
--movement.MovementFacilityId [Location],

ul.zipcode,
UL.state,
pfi.Quantity [Pieces],

/*STUFF((SELECT ', '+ ord2.ServiceProviderID
FROM dbo.tagnet_AppointmentSPN_orders ord2
WHERE ord2.partnerprimaryorderid = orders.partnerprimaryorderid
AND jobtype = 'delivery'
AND OrderState NOT IN(10,50,82)
AND ord2.ServiceProviderID NOT IN (
    SELECT ServiceProviderID FROM tagnet_AppointmentSPN_ServiceProviders
    WHERE ISNULL(MasterSPCode, '' ) <> '')
GROUP BY ord2.partnerprimaryorderid, ord2.ServiceProviderID
FOR xml PATH ('')), 1, 1, ''
) ServiceProviders,

STUFF((SELECT ', '+ ord2.OrderStatus
FROM dbo.tagnet_AppointmentSPN_orders ord2
WHERE ord2.partnerprimaryorderid = orders.partnerprimaryorderid
AND jobtype = 'delivery'
AND OrderState NOT IN(10,50,82)
GROUP BY ord2.partnerprimaryorderid, ord2.OrderStatus
FOR xml PATH ('')), 1, 1, ''
) OrderStatus,

STUFF((SELECT ', '+ ord2.ServiceLevel
FROM dbo.tagnet_AppointmentSPN_orders ord2
WHERE ord2.partnerprimaryorderid = orders.partnerprimaryorderid
AND jobtype = 'delivery'
AND OrderState NOT IN(10,50,82)
GROUP BY ord2.partnerprimaryorderid, ord2.ServiceLevel
FOR xml PATH ('')), 1, 1, ''
) ServiceLevel,*/

Headers.DateAdded,
ISNULL(onbscan.onb, MAX(VP.puActualArrive)) as [Onboard],

/*(SELECT MIN(DR.EventDate)
FROM dbo.tagnet_AppointmentDispatchSPN_DailyResources dr, 
dbo.tagnet_AppointmentDispatchSPN_Job2Resource jr, dbo.tagnet_appointmentSPN_Orders ord
WHERE dr.ResourceID = jr.ResourceID
AND ord.JobRecID =jr.JobRecID
AND ord.partnerprimaryorderid = orders.partnerprimaryorderid) [Scheduled For],*/

MAX(ConfirmedDL.lastdl) as [Delivered]
--CASE WHEN COUNT(DISTINCT returnservice.partnerprimaryorderid) > 0 THEN 'TRUE' ELSE 'FALSE' END AS [Return],
--CASE WHEN COUNT(ld.ServiceProviderID) > 0 THEN 'TRUE' ELSE 'FALSE' END AS [Final Mile?]
--notes.NoteCode
--headers.Reference2, 
--orders.DLName,
--orders.OrderStatus,
--CAST(MAX(eta.ArrivalDateB) as date) [ETA]
--CASE WHEN (SELECT COUNT(notecode) FROM dbo.tagnet_AppointmentSPN_OrderNotes notes WHERE orders.PartnerPrimaryOrderID = notes.PartnerPrimaryOrderID AND notecode = 'CV') > 0 THEN 1 ELSE 0 END [CV]


FROM dbo.tagnet_appointmentSPN_Orders as Orders

INNER JOIN dbo.tagnet_AppointmentSPN_Partners as Partners
ON Partners.PartnerID = Orders.PartnerID

LEFT JOIN dbo.tagnet_AppointmentSPN_PartnerOrderHeaders as Headers
ON Headers.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID

LEFT JOIN (SELECT PartnerPrimaryOrderID, DLActualArrive, PUActualArrive
FROM dbo.tagnet_appointmentSPN_Orders
WHERE Jobtype = 'vendor_pickup'
AND OrderStatus !='Canceled/Ignore') as VP
ON VP.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID

LEFT JOIN ( SELECT PartnerPrimaryOrderID, ReferenceType, Reference
FROM dbo.tagnet_AppointmentSPN_PartnerOrderAdditionalReferences
WHERE ReferenceType = 'TG') as Ref
ON Orders.PartnerPrimaryOrderID = Ref.PartnerPrimaryOrderID

LEFT JOIN (SELECT PartnerPrimaryOrderID, MAX(DLActualArrive) lastdl
FROM dbo.tagnet_appointmentSPN_Orders
WHERE Jobtype = 'delivery'
AND Orderstatus !='Canceled/Ignore'
AND Orderstatus IN('Delivered and Approved', 'Confirmed Returned', 'Confirmed Destroyed','Orginal Return','LINEHAUL_RETURN')
GROUP BY PartnerPrimaryOrderID) as ConfirmedDL
ON ConfirmedDL.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID

LEFT JOIN (SELECT PartnerPrimaryOrderID, DLActualArrive, DLZipcode, OrderStatus
FROM dbo.tagnet_appointmentSPN_Orders
WHERE Jobtype = 'delivery'
AND Orderstatus !='Canceled/Ignore') as DLstate
ON DLstate.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID

LEFT JOIN (SELECT b.PartnerPrimaryOrderID, MIN(a.MovementDate) onb 
FROM dbo.tagnet_AppointmentSPN_OrderMovementEvents a
INNER JOIN dbo.tagnet_appointmentSPN_Orders b ON b.jobrecid = a.JobRecID
WHERE a.movementcode IN ('SetOnboardScan','SetTruckLoad','SetTruckUnload')
and MovementFacilityId NOT IN('ASN', 'NC012', 'IL012', 'WA029', 'DDDC', 'WDDC', 'WCDC', 'ACKTX', 'CA043', 'CO007','LVSAC','NC011', 'NJ008', 'SCDCH', 'SCDCO','SCDDP','SCDDV','SCDPT')
GROUP BY b.PartnerPrimaryOrderID) onbscan ON
onbscan.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID

LEFT JOIN (SELECT origin.partnerprimaryorderid, origin.AddressType, origin.Name, origin.City, origin.State, origin.Zipcode, spn.ServiceProviderID, origin.Address1
FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints origin
LEFT JOIN tagnet_AppointmentSPN_ServiceProviders spn on spn.ServiceProviderID = LEFT(origin.Name, 5)
WHERE Addresstype = 'LD') as LD
ON headers.PartnerPrimaryOrderID = LD.PartnerPrimaryOrderID

LEFT JOIN (SELECT
partnerprimaryorderid,
SUM(QuantityOnboarded) QuantityOnboarded,
sum(Quantity) Quantity
FROM tagnet_AppointmentSPN_PartnerFreightItems
GROUP BY partnerprimaryorderid
) pfi on
pfi.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID

LEFT JOIN (SELECT partnerprimaryorderid,AddressType, Name, City, State, Zipcode
FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints
WHERE Addresstype = 'UL') as UL
ON headers.PartnerPrimaryOrderID = UL.PartnerPrimaryOrderID

LEFT JOIN (SELECT PartnerPrimaryOrderID, DLActualArrive, OrderStatus, servicelevel
FROM dbo.tagnet_appointmentSPN_Orders
WHERE ServiceLevel = 'return'
AND Orderstate NOT IN (10,50,82)
) as returnservice
ON returnservice.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID

LEFT JOIN (SELECT PartnerPrimaryOrderID, MAX(createdat) ETAcreated
FROM dbo.tagnet_AppointmentSPN_ETA
GROUP by PartnerPrimaryOrderID) etac ON etac.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID

LEFT JOIN  dbo.tagnet_AppointmentSPN_ETA as eta
ON eta.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID
AND eta.CreatedAt = etac.ETAcreated 

left join dbo.tagnet_AppointmentSPN_OrderNotes as notes
on notes.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID

--outer apply ( select OrderState
--from dbo.tagnet_appointmentSPN_Orders

/*left join(select PartnerPrimaryOrderID, city
from dbo.tagnet_AppointmentSPN_PartnerAddressPoints) as pap
on orders.PartnerPrimaryOrderID=pap.PartnerPrimaryOrderID*/

/*outer apply(select ome.*, o.partnerprimaryorderID
from dbo.tagnet_AppointmentSPN_OrderMovementEvents as ome
join dbo.tagnet_AppointmentSPN_Orders as o
on ome.JobRecID=o.JobRecID
where movEvents.MovementCode in ('Setonboardscan', 'SetTruckload', 'SetTruckunload', 'outfordelivery')
and movEvents.PartnerPrimaryOrderID= orders.PartnerPrimaryOrderID) movement*/



WHERE OrderState NOT IN (10,50,82)
AND Dateadded >= '2021-08-01 00:00:00.000'
--and dateadded < '2021-06-09 00:00:00.000'
--AND orders.PartnerID NOT IN('999','3','9263', '99')
--and orders.PartnerID in ('341', '343', '339')
--AND Orders.PartnerID IN('263')
--AND Orders.PartnerID IN('367')
AND Orders.PartnerID IN('453', '454')
and ConfirmedDL.lastdl is null
and ld.city not like ('%Perris%')
--AND Orders.PartnerID IN('361', '171')
--AND partners.Partnername like '%Residential Direct%'
--AND headers.shippername in ('Rove', 'Four Hands', 'Houston Houston')
--and ld.Address1 like '%5600 Knot%'
--AND Orders.PartnerID IN('213','208','209','212','210','211', '272', '355', '274')
--and orders.PartnerID in ('453')
--AND Orders.PartnerID IN('213','208','209','212','210','211', '355')
--and confirmedDL.lastdl is null



--)

GROUP BY
Partners.PartnerName,
Headers.ShipperName,
ld.Zipcode,
ul.zipcode,
UL.state,
--pap.city,
--movement.MovementCode,
--movement.MovementDate,
--movement.MovementFacilityId,
Ref.Reference,
Orders.PartnerPrimaryOrderID,
Orders.PartnerID,
Headers.DateAdded,
--orders.ServiceProviderID,
onbscan.onb,
--notes.notecode,
ConfirmedDL.lastdl,
ld.City,
pfi.Quantity
--headers.Reference2,
--orders.dlName,
--orders.orderstatus

ORDER BY Headers.DateAdded DESC


  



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
recipients = ['user_db5228@example.com']
#recipients = ['user_17a4fe@example.com']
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
    text = msg.as_string()
    server.sendmail(fromaddr, recipients, text)
    server.quit()

def main():
    StoredProcedure2Csv()
    ExcelTabs()
    email_data()

main()