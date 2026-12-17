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


summaryname = ('Harbor Freight Delivery Report '+ date.today().strftime('%Y%m%d'))
name = ('HarborFreightDeliveryReport_' + date.today().strftime('%Y%m%d'))

server = 'masked-server.example.local' 
database = 'tagnet' 
username = 'masked_user' 
password = '********'
sql = '''

SELECT
Partners.PartnerName [Customer],
LD.Name AS [Shipper],
--Orders.PartnerID,
--Headers.DateAdded,
Orders.PartnerPrimaryOrderID,
headers.Reference1,
headers.Reference2,
Orders.JobType,
Orders.PUZipcode [Child PuZip],
Orders.OrderStatus,
Orders.servicelevel,

LD.City AS [PUCity],
LD.State AS [PUState],
LD.Zipcode AS [PUZip],
UL.Name AS [Consignee],  
UL.City AS [DLCity],
UL.State AS [DLState],
UL.Zipcode AS [DLZip],

Orders.DLEmail,

Orders.ServiceProviderID [ServiceProvider],
(SELECT Zone
FROM dbo.tagnet_Geo_Zipcode2Zone AS GeoZ
WHERE GeoZ.Destination_Zipcode = Orders.DLZipcode
AND GeoZ.Origin_Zipcode = Orders.PUZipcode
AND GeoZ.PartnerID = Orders.PartnerID) AS [Zone],

(SELECT Distance
FROM dbo.tagnet_Geo_Zipcode2Zone AS GeoZ
WHERE GeoZ.Destination_Zipcode = Orders.DLZipcode
AND GeoZ.Origin_Zipcode = Orders.PUZipcode
AND GeoZ.PartnerID = Orders.PartnerID) AS [Miles],

(SELECT SUM(QuantityOnboarded)
FROM dbo.tagnet_AppointmentSPN_PartnerFreightItems as items
WHERE items.PartnerPrimaryOrderID = Orders.partnerprimaryorderid) as [QuantityOnboarded],

--CAST(MIN(VP.DLActualArrive) as date) [Last Onboard],
--CAST(MAX(eta.ArrivalDateB) as date) [ETA],
max(vp.PURequireWindowStart) [Order Created],
--max(re.notedate),
case when orders.jobtype = 'Pickup' then isnull(MIN(vendor.PUActualArrive), Onbdate.onb) else isnull(MIN(del.PUActualArrive), onbdate.onb) end  [Actual Pickup Date],
onbdate.onb [Confirmed/Received at Delivery Location],
case when orders.jobtype = 'Delivery' then fa.note else 'NULL' end [First Offer Delivery Date],
--CAST(MAX(re.NoteDate) as date) [Last RE],
CAST(MAX(ScheduledFor.ScheduledForDate) as date) [Current Scheduled Delivery Date],
deldate.deliverydate [Actual Delivery Date],

--case when CAST(MAX(Orders.DLActualArrive) as date) >= cast(getdate() as date) and CAST(MAX(Orders.DLActualArrive) as date) < cast(getdate()-3 as date) then CAST(MAX(Orders.DLActualArrive) else 'null'

CAST(orderslome.movementdate as date) [LastMovementDate],
orderslome.MovementFacilityId,
orderslome.MovementCode


--skus.skulist SkuList

FROM dbo.tagnet_AppointmentSPN_Orders Orders

INNER JOIN dbo.tagnet_AppointmentSPN_Partners AS Partners
ON Partners.PartnerID = Orders.PartnerId

INNER JOIN dbo.tagnet_AppointmentSPN_PartnerOrderHeaders as Headers
ON Orders.PartnerPrimaryOrderID = Headers.PartnerPrimaryOrderID

outer apply (select CAST(MAX(O.DLActualArrive) as date) deliverydate
FROM dbo.tagnet_AppointmentSPN_Orders O
where jobtype = 'Delivery'
and o.partnerprimaryorderid = orders.partnerprimaryorderid) deldate

LEFT JOIN (SELECT PartnerPrimaryOrderID, DLActualArrive, purequirewindowstart
FROM dbo.tagnet_AppointmentSPN_Orders
WHERE jobtype in ('vendor_pickup', 'pickup') AND OrderStatus NOT IN('10', '50','82')) VP
ON VP.PartnerPrimaryOrderID = Orders.partnerprimaryorderid



LEFT JOIN (SELECT PartnerPrimaryOrderID, MAX(createdat) ETAcreated
FROM dbo.tagnet_AppointmentSPN_ETA
GROUP by PartnerPrimaryOrderID) etac ON etac.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID

left join (select max(a.EventDate) eventdate, c.PartnerPrimaryOrderID
from tagnet.[dbo].[tagnet_AppointmentDispatchSPN_DailyResources] a
INNER JOIN [dbo].[tagnet_AppointmentDispatchSPN_Job2Resource] b
  ON a.[ResourceID] = b.[ResourceID]
INNER JOIN [dbo].[tagnet_AppointmentSPN_Orders] c
  ON b.JobRecID = c.JobRecID
  where c.JobType = 'PICKUP'
  group by c.PartnerPrimaryOrderID) schdate ON schdate.partnerprimaryorderid = orders.PartnerPrimaryOrderID

  left join (select max(a.EventDate) eventdate, c.PartnerPrimaryOrderID
from tagnet.[dbo].[tagnet_AppointmentDispatchSPN_DailyResources] a
INNER JOIN [dbo].[tagnet_AppointmentDispatchSPN_Job2Resource] b
  ON a.[ResourceID] = b.[ResourceID]
INNER JOIN [dbo].[tagnet_AppointmentSPN_Orders] c
  ON b.JobRecID = c.JobRecID
  where c.JobType = 'Delivery'
  group by c.PartnerPrimaryOrderID) schdate2 ON schdate.partnerprimaryorderid = orders.PartnerPrimaryOrderID

LEFT JOIN  dbo.tagnet_AppointmentSPN_ETA as eta
ON eta.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID
AND eta.CreatedAt = etac.ETAcreated

outer apply ( select top 1 o.serviceproviderID
from dbo.tagnet_AppointmentSPN_Orders O
where jobtype = 'Pickup'
and o.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID

)lh

  outer apply (SELECT partnerprimaryOrderID, PUActualArrive
    FROM dbo.tagnet_appointmentSPN_Orders ord
    WHERE jobtype in ('vendor_pickup', 'pickup')
        AND OrderState NOT IN (10,50,82)
        and ord.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
        ) vendor


      outer apply (SELECT partnerprimaryOrderID, PUActualArrive
    FROM dbo.tagnet_appointmentSPN_Orders ord
    WHERE jobtype = 'Delivery'
        AND OrderState NOT IN (10,50,82)
        and ord.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID
        ) del
    

LEFT JOIN (SELECT jobrecid
FROM dbo.tagnet_AppointmentSPN_Orders
WHERE OrderState IN('68', --Claims Property Damage
'70', --Claims Resolved
'26', --Completed (NO POD)
'7',--Confirmed Destroyed
--'5',--Delivered and Approved
'9',--Confirmed Returned
'39', --LINEHAUL_CONFIRMED
'58', --LINEHAUL_RETURN
'16', --Claims
'83', --TWE returns
'71') --Pickup Confirmed
AND JobType IN ('Delivery', 'PICKUP')
--AND cast (DLActualArrive as date) < cast (DATEADD(DAY,-1,GETDATE())as date)

) ConfirmedDL
ON ConfirmedDL.jobrecid = Orders.jobrecid

LEFT JOIN (SELECT jobrecid
FROM dbo.tagnet_AppointmentSPN_Orders
WHERE OrderState IN('5')--Delivered and Approved
AND JobType IN ('Delivery', 'PICKUP')
AND cast (DLActualArrive as date) < cast (DATEADD(DAY,-1,GETDATE())as date)

) ConfirmedDL2
ON ConfirmedDL2.jobrecid = Orders.jobrecid



outer apply (select top 1
        substring(ordn.note, 23, 11) note
    from dbo.tagnet_appointmentSPN_ordernotes ordn
    where ordn.partnerid = orders.PartnerID
        and ordn.partnerprimaryorderId = orders.partnerprimaryorderID
        and username in ('TAGNET')
        and ordn.notecode = 'FA'
    --and 
    ORDER BY ordn.notedate desc) fa

LEFT JOIN (SELECT PartnerPrimaryOrderID, NoteCode, NoteDate
FROM dbo.tagnet_AppointmentSPN_OrderNotes
WHERE Notecode = 'RE') as re
ON re.PartnerPrimaryOrderID = Orders.PartnerPrimaryOrderID

LEFT JOIN (SELECT partnerprimaryorderid,AddressType, Name, City, State, Zipcode
FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints
WHERE Addresstype = 'LD') as LD
ON Orders.PartnerPrimaryOrderID = LD.PartnerPrimaryOrderID

LEFT JOIN (SELECT partnerprimaryorderid,AddressType, Name, City, State, Zipcode
FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints
WHERE Addresstype = 'UL') as UL
ON Orders.PartnerPrimaryOrderID = UL.PartnerPrimaryOrderID

LEFT JOIN dbo.tagnet_AppointmentSPN_PartnerFreightItems items
ON items.PartnerPrimaryOrderID = Orders.partnerprimaryorderid

LEFT JOIN (SELECT ord.partnerprimaryorderid, MAX(DR.EventDate) ScheduledForDate
FROM dbo.tagnet_AppointmentDispatchSPN_DailyResources dr,
dbo.tagnet_AppointmentDispatchSPN_Job2Resource jr,
dbo.tagnet_AppointmentSPN_Orders ord
WHERE dr.ResourceID = jr.ResourceID
AND ord.JobRecID =jr.JobRecID
GROUP BY ord.partnerprimaryorderid) ScheduledFor on
Orders.PartnerPrimaryOrderID = ScheduledFor.PartnerPrimaryOrderID

OUTER APPLY(
        SELECT MIN(ome.movementdate) onb
    FROM dbo.tagnet_AppointmentSPN_OrderMovementEvents ome
        JOIN dbo.tagnet_appointmentSPN_Orders ord ON ome.JobRecID = ord.JobRecID
    WHERE ORD.PARTNERID = ORDERS.PARTNERID
    AND ord.partnerprimaryorderid =  Orders.partnerprimaryorderid
    AND  MovementFacilityId NOT IN('ASN', 'NC012', 'IL012', 'WA029', 'DDDC', 'WDDC', 'WCDC', 'ACKTX', 'CA043', 'CO007','LVSAC','NC011', 'NJ008', 'SCDCH', 'SCDCO','SCDDP','SCDDV','SCDPT')
        AND MovementCode IN ('SetOnboardScan','SetTruckLoad','SetTruckUnload')
        
    GROUP BY partnerprimaryorderid) Onbdate

--LAST HUMAN NOTE
LEFT JOIN (SELECT partnerprimaryorderid,
MAX(notedate) MaxDate
FROM dbo.tagnet_AppointmentSPN_ordernotes
WHERE username not IN('DMD','PDIB_SERVICES', 'TAGNET', 'NOTIFICATION_SERVICE', 'GLORIA')
GROUP BY partnerprimaryorderid) MaxDates ON orders.PartnerPrimaryOrderID = MaxDates.PartnerPrimaryOrderID

LEFT JOIN dbo.tagnet_AppointmentSPN_ordernotes ordn on MaxDates.PartnerPrimaryOrderID = ordn.PartnerPrimaryOrderID
AND MaxDates.MaxDate = ordn.NoteDate

LEFT JOIN (SELECT PartnerPrimaryOrderID, SUM(CASE WHEN Status !='Closed' THEN 1 ELSE 0 END) [Open_CTMN_Cases], COUNT(Status) [CTMN_Cases]
FROM tagnet_Catamaran_OrderAttributes
GROUP BY PartnerPrimaryOrderID) cat on cat.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID

-- LAST UNLOAD

LEFT JOIN
(SELECT orders.partnerprimaryorderid,
lomejobrec.movementdate,
lomejobrec.MovementFacilityId,
lomejobrec.MovementCode,
lomejobrec.MovementText

FROM dbo.tagnet_appointmentSPN_Orders orders
LEFT JOIN
(SELECT ome.*
FROM
(SELECT
jobrecid, MAX(MovementDate) lmd
FROM
dbo.tagnet_AppointmentSPN_OrderMovementEvents
WHERE movementcode IN ('SetOnboardScan', 'SetTruckUnload')
GROUP BY
jobrecid) AS lome
INNER JOIN
dbo.tagnet_AppointmentSPN_OrderMovementEvents ome
ON
ome.JobRecID = lome.JobRecID AND
ome.MovementDate = lome.lmd) lomejobrec
ON orders.JobRecID = lomejobrec.JobRecID

LEFT JOIN
(SELECT partnerprimaryorderid, MAX(movementdate) lmd
FROM dbo.tagnet_AppointmentSPN_OrderMovementEvents a
LEFT JOIN dbo.tagnet_appointmentSPN_Orders b
ON a.jobrecid = b.JobRecID
WHERE movementcode IN ('SetOnboardScan', 'SetTruckUnload')
GROUP BY partnerprimaryorderid) pro
ON pro.partnerprimaryorderid = orders.partnerprimaryorderid

WHERE (pro.lmd = lomejobrec.movementdate OR pro.lmd is null)

GROUP BY orders.partnerprimaryorderid,
lomejobrec.movementdate,
lomejobrec.MovementFacilityId,
lomejobrec.MovementCode,
lomejobrec.MovementText) orderslome
ON orderslome.partnerprimaryorderid = orders.partnerprimaryorderid

/*LEFT JOIN (
SELECT pfi1.partnerprimaryorderid,
STUFF((
SELECT ', ' + pfi2.Description
FROM dbo.tagnet_AppointmentSPN_PartnerFreightItems pfi2
WHERE pfi2.PartnerPrimaryOrderID = pfi1.PartnerPrimaryOrderID
FOR XML PATH (''))
,1,2,'') as skulist
FROM dbo.tagnet_AppointmentSPN_PartnerFreightItems pfi1
GROUP BY pfi1.partnerprimaryorderid) skus
ON skus.PartnerPrimaryOrderID = orders.PartnerPrimaryOrderID*/

WHERE
Orders.JobType in ('Delivery', 'Pickup')
AND Orders.OrderState NOT IN('10', --Canceled Delivery
'50', -- Stop Automation / Ignore
'82', --Ignore Child
'73', --To Be Disposed
'66') --Original Returned
AND Orders.PartnerID NOT IN('3', --Ghost Orders
'99', --TESTING 3GTMS
'999') --TESTING ACCOUNT
AND ConfirmedDL.jobrecid IS NULL
AND ConfirmedDL2.JobRecID is Null
AND orders.ServiceProviderID NOT IN (
    SELECT ServiceProviderID FROM tagnet_AppointmentSPN_ServiceProviders
    WHERE ISNULL(MasterSPCode, '' ) <> ''
)

and orders.partnerID = 563

--and orders.PartnerPrimaryOrderID = '563U1357090'

--and (Orders.DLActualArrive) is null



 --AND orders.orderstate IN(5)

GROUP BY
Partners.PartnerName,
fa.note,
Orders.PartnerPrimaryOrderID,
headers.Reference1,
headers.Reference2,
Orders.JobType,
Orders.PUZipcode,
orders.PartnerID,
Orders.OrderStatus,
Orders.servicelevel,
Orders.DLZipcode,
Orders.DLEmail,
orderslome.movementdate,
orderslome.MovementFacilityId,
orderslome.MovementCode,
orderslome.MovementText,
lh.ServiceProviderID,
deldate.deliverydate,

ordn.NoteDate,
schdate.eventdate,

LD.Name,
LD.City,
LD.State,
LD.Zipcode,
onbdate.onb,
UL.Name,
UL.City,
UL.State,
UL.Zipcode,
Orders.ServiceProviderID,
Open_CTMN_Cases,
CTMN_Cases
--,skus.skulist

ORDER BY Orders.PartnerPrimaryOrderID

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
format6 = workbook.add_format({'num_format': 'mm/dd/yy', 'bold': False})

smtp2 = 'smtp-relay.example.com'
port2 = 25
fromaddr = 'user_6d686e@example.com'
recipients = ['user_f2e488@example.com',
'user_a68436@example.com',
'user_460f83@example.com',
'user_c48433@example.com',
'user_1d76ce@example.com', 'user_17a4fe@example.com' 
]

#recipients = ['user_17a4fe@example.com', 'user_1d76ce@example.com', 'user_f374a7@example.com']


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
    writer = pd.ExcelWriter(excelfile, engine='xlsxwriter',datetime_format='mmm dd yyyy hh:mm:ss', date_format='mmmm dd yyyy')
    workbook = writer.book
    df = pd.read_csv(csvfile, encoding='utf-8')
    df.to_excel(writer, sheet_name = 'Orders', index=False, encoding='utf-8')


    w0 = writer.sheets['Orders']
    w0.set_column('A:B', 40)
    w0.set_column('C:D', 40)
    w0.set_column('E:M', 40)
    w0.set_column('V:X', 40)
    w0.set_column('Y:AD', 40)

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
