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


summaryname = ('Design Within Reach Deliveries Report '+ date.today().strftime('%m/%d/%y'))
name = 'Delivery Data'
server = 'masked-server.example.local' 
database = 'tagnet' 
username = 'masked_user' 
password = '********'
sql = '''
        SELECT 
            partners.PartnerName AS [Customer Name], 
            --headers.DateAdded AS [Registration Date], 
            headers.PartnerPrimaryOrderID AS [Tracking Number],
            orders.ServiceProviderID as [Service Provider ID],
            --orders.JobType, //expected to be 'delivery'
            (CASE WHEN orders.OrderState IN('5') THEN 'Delivered'
            WHEN orders.OrderState IN('7','16','66','68','69','70') THEN 'Closed'
            WHEN orders.OrderState IN('9') THEN 'Returned'
            ELSE orders.OrderStatus END) AS [Status],

            orders.ServiceLevel as [Service Level],
            headers.ShipperName as [Shipper Name],
            headers.Reference1 AS [Sales Order],
            headers.Reference2 AS [PO Number],
            orders.DLName   AS [Consignee Name],
            orders.DLCity   AS [Consignee City],
            orders.DLState AS [Consignee State],    
            orders.DLZipcode AS [Consignee Zip],
            --vp.PUActualArrive as [Pickup Date],
            format ((CASE WHEN vp.DLActualArrive IS NULL then onboard.MovementDate ELSE vp.DLActualArrive END),'yyyy-MM-dd HH:mm:ss') AS [Onboard Date],
            --orders.DLActualArrive as [Delivery Date],
            format (MIN(vp.PUActualArrive),'yyyy-MM-dd HH:mm:ss') [Pickup],
            FORMAT(orders.DLActualArrive,'yyyy-MM-dd') as [Delivery Date],
            FORMAT(LatestETA.FinalMileETA,'yyyy-MM-dd') as [FinalMileETA],
            ISNULL(n.Note, '') AS [First Offered Date],
            --COUNT(items.ItemID) [Items],
            SUM(items.Quantity) [Pieces],
            SUM(items.Weight) [Weight],

            (SELECT top 1 Zone
            FROM dbo.tagnet_Geo_Zipcode2Zone AS GeoZ
            WHERE GeoZ.Destination_Zipcode = orders.DLZipcode
            AND GeoZ.Origin_Zipcode = orders.PUZipcode
            AND GeoZ.PartnerID = '2') AS [Zone]

            FROM  [dbo].[tagnet_AppointmentSPN_PartnerOrderHeaders] headers

            INNER JOIN [dbo].[tagnet_AppointmentSPN_Partners] partners
                ON headers.PartnerID = partners.PartnerID

            INNER JOIN [dbo].[tagnet_AppointmentSPN_Orders] orders
                ON orders.PartnerPrimaryOrderID = headers.PartnerPrimaryOrderID

            LEFT JOIN [dbo].[tagnet_AppointmentSPN_Orders] vp
                ON headers.PartnerPrimaryOrderID = vp.PartnerPrimaryOrderID
                    AND vp.JobType  IN ('VENDOR_PICKUP','PICKUP')
                    AND vp.OrderState NOT IN (10, 50)
                    AND vp.DLActualArrive IS NOT NULL
                
            OUTER APPLY (SELECT TOP 1 * 
                        FROM tagnet_AppointmentSPN_OrderMovementEvents 
                        WHERE JobRecID IN (SELECT JobRecID 
                                        FROM tagnet_AppointmentSPN_Orders 
                                        WHERE PartnerPrimaryOrderID = headers.PartnerPrimaryOrderID 
                                        AND MovementCode = 'SetOnboardScan')) onboard
            
            LEFT JOIN dbo.tagnet_AppointmentSPN_PartnerFreightItems items
                ON items.PartnerPrimaryOrderID = headers.PartnerprimaryorderID

            LEFT JOIN dbo.tagnet_AppointmentSPN_OrderNotes n
                ON headers.PartnerPrimaryOrderID = n.PartnerPrimaryOrderID
                AND n.NoteCode = 'CP'

            OUTER APPLY(
                SELECT top 1 ArrivalDateB as FinalMileETA 
                FROM tagnet_AppointmentSPN_ETA
                WHERE PartnerPrimaryOrderID = headers.PartnerPrimaryOrderID
                ORDER BY CreatedAt DESC
            ) LatestETA

            WHERE orders.OrderState IN (5, 7, 9, 16, 66, 68, 69, 70)
            AND orders.Jobtype IN ('DELIVERY')
            AND orders.ServiceProviderID NOT IN (
                SELECT ServiceProviderID FROM tagnet_AppointmentSPN_ServiceProviders
                WHERE ISNULL(MasterSPCode, '' ) <> ''
                )
            AND orders.DLActualArrive >= getdate()-120 
            AND orders.DLActualArrive < getdate()
            and partners.PartnerID = '809'
            --AND ((@PartnerID IS NULL AND headers.PartnerID IN (SELECT PartnerID FROM tagnet_User2Partner WHERE UserName = @Username))
        --  OR (@PartnerID IS NOT NULL AND headers.PartnerID = @PartnerID))
            --  AND headers.ShipperName IN (SELECT ShipperName
            --                          FROM tagnet_User2Shipper 
            --                          WHERE UserName = @Username)
            --  )
            GROUP BY
            headers.PartnerPrimaryOrderID, 
            partners.PartnerName,
            orders.ServiceProviderID,
            orders.OrderState,
            orders.OrderStatus,
            orders.ServiceLevel,
            headers.ShipperName,
            headers.Reference1,
            headers.Reference2,
            --ServiceProviderID,
            orders.PUName,
            headers.DateAdded,
            orders.DLName,
            orders.DLCity,
            orders.DLState, 
            orders.DLZipcode,
            orders.DLActualArrive,
            orders.PUZipcode,
            n.Note,
            LatestETA.FinalMileETA,
			(CASE WHEN vp.DLActualArrive IS NULL then onboard.MovementDate ELSE vp.DLActualArrive END)

            ORDER BY orders.DLActualArrive

    '''

csvfile = 'E:\\Python code\\files\\'+name+'.csv'
excelfile = 'E:\\Python code\\files\\'+name+'.xlsx'
workbook  = xlsxwriter.Workbook(excelfile)
workbook.close()
writer = pd.ExcelWriter(excelfile, engine='xlsxwriter')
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
recipients = ['user_af516c@example.com']
#recipients = ['user_5c110e@example.com']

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
    w0.set_column('E:N', 24)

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