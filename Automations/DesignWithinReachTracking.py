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


summaryname = ('Design Within Reach Tracking Report '+ date.today().strftime('%m/%d/%y'))
name = 'Tracking Data'
server = 'masked-server.example.local' 
database = 'tagnet' 
username = 'masked_user' 
password = '********'
sql = '''
  SELECT
                partners.PartnerName AS [Customer Name]
                , headers.DateAdded AS [Registration Date]
                ,(CASE WHEN headers.PartnerID IN (811, 304) then ct.Customtracking else  headers.PartnerPrimaryOrderID END) as [Tracking Number]
                , vp.PUActualArrive as [Pickup Date]
                , (CASE WHEN vp.DLActualArrive IS NULL then ob2.MovementDate ELSE vp.DLActualArrive END) as [Onboard Date]
                , [dbo].[tagnet_AppointmentSPN_GetOrderETA](headers.PartnerID, headers.PartnerPrimaryOrderID) as FinalMileETA
                , doi.EventResourceDate as [Scheduled Delivery Date]
                -- , doi.DLActualArrive as [Delivery Date]
                -- , DATEDIFF(day,headers.DateAdded,getDate()) as 'Number Of Days'
                , orders.ServiceProviderID
                , orders.JobType        
                , orders.ServiceLevel       
                , (CASE 
                        WHEN orders.OrderState IN (14,10,22,13,82,23,53,32,50,19,83,72,44,84,45,46,47,55,48,4) THEN 'Email customer care'
                    WHEN orders.OrderState IN (17,60, 12) THEN orders.OrderStatus
                    WHEN orders.OrderState IN (68,16,70,79) THEN 'Claim issues'
                    WHEN orders.OrderState IN (9,5,7,20,54,73) AND orders.JobType = 'delivery' THEN 'Delivery and approved'
                    WHEN orders.OrderState IN (9,5,7,20,54,73) AND orders.JobType != 'delivery' THEN 'Pickup Received' -- change for pu
                    WHEN orders.OrderState IN (26) AND orders.JobType = 'delivery' THEN 'Delivery attempted'
                    WHEN orders.OrderState IN (26) AND orders.JobType != 'delivery' THEN 'Pickup attempted'
                    WHEN orders.OrderState IN (1,92) THEN
                        (CASE 
                            WHEN vp.PartnerPrimaryOrderID IS NULL
                                THEN 'Order Acknowledged'
                                ELSE 'Linehaul Transit'
                        END)
                    WHEN orders.OrderState IN (49,18,91,51,67,57,64,43,58,42,66,11,81,80,28,27,86,63,6,8,88) THEN 'Linehaul Transit'
                    WHEN orders.OrderState IN (62) THEN 'N/A'
                    --WHEN orders.OrderState IN (40) THEN 'foo' /*Only show whats on delivery leg*/
                                        WHEN orders.OrderState IN (37) AND vp.JobType = 'PICKUP' THEN 'Ready for Pickup at Residence'
                    WHEN orders.OrderState IN (37)  THEN 'Ready for Pickup at Vendor'
                    WHEN orders.OrderState IN (85,61,2,24,15,36,120) THEN 'Ready to schedule'
                    WHEN orders.OrderState IN (3,34,35,33) THEN CONCAT('Scheduled for ', orders.JobType)
                    WHEN orders.OrderState IN (39,71) THEN 'Vendor pickup is confirmed'
                    WHEN orders.OrderState IN (38,87,41) THEN 'Vendor pickup is scheduled'
                    ELSE 'Linehaul Transit' END) as Status
                    -- , orders.OrderStatus as State    
                    , headers.ShipperName   
                    , headers.Reference1 AS [Sales Order]
                    , headers.Reference2 AS [PO Number]
                    , orders.DLName AS [Consignee Name]
                    , orders.DLCity AS [Consignee City]
                    ,orders.DLAddress1 as [Address]
                    , orders.DLState AS [Consignee State]   
                    , orders.DLZipcode AS [Consignee Zip]
                    , orders.DLPhone AS [Consignee Phone]
                    , orders.DLEmail AS [Consignee Email]
                , headers.PartnerPrimaryOrderID
            FROM
                [dbo].[tagnet_AppointmentSPN_PartnerOrderHeaders] headers
                INNER JOIN
                [dbo].[tagnet_AppointmentSPN_Partners] partners
                ON headers.PartnerID = partners.PartnerID
                INNER JOIN
                [dbo].[tagnet_AppointmentSPN_Orders] orders
                ON orders.PartnerID = headers.PartnerID
                AND orders.PartnerPrimaryOrderID = headers.PartnerPrimaryOrderID
                LEFT JOIN tagnet_AppointmentSPN_Orders vp
                ON headers.PartnerPrimaryOrderID = vp.PartnerPrimaryOrderID
                    AND vp.JobType  IN ('VENDOR_PICKUP','PICKUP')
                    AND vp.OrderState NOT IN (10, 50)
                    AND vp.DLActualArrive IS NOT NULL
                LEFT JOIN tagnet_AppointmentDispatchSPN_OrderInfo doi on doi.JobRecID = orders.JobRecID
                    and doi.JobType = 'DELIVERY' AND doi.OrderState  IN (34, 3)
                    OUTER APPLY (SELECT top 1 * FROM tagnet_AppointmentSPN_OrderMovementEvents WHERE JobRecID IN (SELECT JobRecID FROM tagnet_AppointmentSPN_Orders WHERE PartnerPrimaryOrderID = headers.PartnerPrimaryOrderID AND MovementCode = 'SetOnboardScan')) ob2

                    OUTER APPLY (
                    SELECT (stuff((SELECT distinct ', '+  ome.Reference
                                    FROM
                                        tagnet_AppointmentSPN_PartnerOrderAdditionalReferences ome

                                    WHERE ReferenceType = 'Tracking'
                                        and ome.PartnerPrimaryOrderID = headers.PartnerPrimaryOrderID
                                    FOR xml PATH ('')), 1, 1, ''
                        ) ) as Customtracking
                    ) ct
            WHERE 
          --  orders.CreatedDate >= getdate()-7 AND
           -- orders.CreatedDate < getdate() AND
            orders.OrderState NOT IN (5, 10, 50, 9, 7, 26, 82, 73, 13, 26, 54, 16)
                AND
                orders.Jobtype IN ('DELIVERY', 'PICKUP')
                AND
                ISNULL(orders.BillingStatusCode, '') = ''
                and partners.PartnerID = '809'
                --AND
                -- (@PartnerID    IS NULL OR (headers.PartnerID = @PartnerID))
            --    (@partnerIDLocal IS NULL OR headers.PartnerID = @partnerIDLocal OR headers.PartnerID IN (SELECT PartnerID
              --  FROM tagnet_User2Partner
                --WHERE UserName = @usernameLocal))
             --   AND headers.ShipperName IN (
      --      SELECT ShipperName
      --          FROM tagnet_User2Shipper
       --         WHERE UserName = @usernameLocal
    --    )
            ORDER BY DateAdded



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