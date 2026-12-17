import time
import datetime
import pyodbc
import pandas as pd
import numpy as np
import unicodecsv as csv
import xlsxwriter
from xlsxwriter.utility import xl_rowcol_to_cell
import sys

import smtplib
from email.mime.multipart import MIMEMultipart
from email.mime.base import MIMEBase
from email.mime.text import MIMEText
from email import encoders


query_name = 'No Call No Show / Split Shipment Codes '
excelfile = 'E:\\Python code\\files\\temp1.xlsx'
time_1 = time.strftime('%Y%m%d')


def grab_data_email():
    server = 'masked-server.example.local'
    database = 'tagnet'
    username = 'masked_user'
    password = '********'
    sql = '''

    DECLARE @yesterday DATETIME;
    SELECT @yesterday = DATEADD(DAY, -1, GETDATE())
    SELECT 
        o.PartnerPrimaryOrderID, 
        --JobControlNumber, 
        PartnerReference2 [LoadID], 
        LEFT(puname,5) [Origin], 
        LEFT(dlname,5) [Destination],
        onb.qonb [ItemsOnb],
        count(DISTINCT ul.MovementItem) [ItemsUnloaded],
        CAST(MAX(ul.movementdate) as date) [UnLoadedOn]
    FROM  tagnet_appointmentspn_orders o
    
    OUTER APPLY (SELECT ome.* FROM tagnet_appointmentspn_ordermovementevents  ome
    INNER JOIN tagnet_appointmentspn_orders ord
    ON ome.jobrecid = ord.jobrecid
    WHERE movementcode IN ( 'SetTruckUnload' )
    AND ord.partnerprimaryorderid = o.partnerprimaryorderid
    AND movementtext LIKE '%' + o.partnerreference2 + '%'
    ) UL

    OUTER APPLY (SELECT SUM(pfi.QuantityOnboarded) [qonb] FROM [dbo].[tagnet_AppointmentSPN_PartnerFreightItems]  pfi
    WHERE pfi.partnerprimaryorderid = o.partnerprimaryorderid
    GROUP BY partnerprimaryorderid
    ) onb
    
    
    WHERE EXISTS(SELECT movementcode,
    ome.jobrecid,
    movementdate
    FROM  tagnet_appointmentspn_ordermovementevents ome
    INNER JOIN tagnet_appointmentspn_orders ord
    ON ome.jobrecid = ord.jobrecid
    WHERE movementcode IN ( 'SetTruckLoad' )
    AND ord.partnerprimaryorderid = o.partnerprimaryorderid
    AND movementtext LIKE '%' + o.partnerreference2 + '%')
    AND EXISTS(SELECT movementcode,
    ome.jobrecid,
    movementdate
    FROM  tagnet_appointmentspn_ordermovementevents ome
    INNER JOIN tagnet_appointmentspn_orders ord
    ON ome.jobrecid = ord.jobrecid
    WHERE movementcode IN ( 'SetTruckUnload' )
    AND ord.partnerprimaryorderid = o.partnerprimaryorderid
    AND movementtext LIKE '%' + o.partnerreference2 + '%'
    AND movementdate >= Dateadd(d, -14, Getdate())
    AND movementdate <= Dateadd(dd, +1, Getdate())
     )
       --AND partnerprimaryorderid = '208U64677'
       AND jobtype = 'LINEHAUL'
       --AND orderstate = 39
       AND PartnerReference2 IS NOT NULL
       AND PartnerReference2 <> ''
       AND ((SELECT TOP 1 od.PUName
             FROM  tagnet_appointmentspn_orders od
             WHERE PartnerID = o.PartnerID AND PartnerPrimaryOrderID = o.PartnerPrimaryOrderID AND JobType = 'DELIVERY') <> o.DLName)
       AND EXISTS (SELECT *
             FROM  tagnet_AppointmentSPN_OrderNotes
             WHERE PartnerID = o.PartnerID AND PartnerPrimaryOrderID = o.PartnerPrimaryOrderID
            AND NoteCode IN ('SS')
            AND NoteDate >= @yesterday
              --AND username IN ('GLORIA','SPTSHP')
              )
      
       AND (SELECT COUNT(DISTINCT MovementItem)
         FROM
           tagnet_AppointmentSPN_OrderMovementEvents
         WHERE
           JobRecID IN (SELECT JobRecID FROM tagnet_AppointmentSPN_Orders
         WHERE PartnerPrimaryOrderID = o.PartnerPrimaryOrderID
             AND ( movementtext LIKE '%' + left(o.DLName,5) + '%' OR movementtext LIKE '%' + o.PartnerReference2 + '%' )
             AND movementcode IN ( 'SetTruckUnload' ))
             AND ISNULL (MovementItem , '') <> '') <
         (SELECT COUNT(DISTINCT MovementItem)
         FROM tagnet_AppointmentSPN_OrderMovementEvents
            WHERE JobRecID IN (SELECT JobRecID
         FROM tagnet_AppointmentSPN_Orders
            WHERE PartnerPrimaryOrderID = o.PartnerPrimaryOrderID)
           AND ISNULL (MovementItem , '') <> '')
       AND (SELECT COUNT(DISTINCT MovementItem)
         FROM
           tagnet_AppointmentSPN_OrderMovementEvents
         WHERE
           JobRecID IN (SELECT JobRecID FROM tagnet_AppointmentSPN_Orders
         WHERE PartnerPrimaryOrderID = o.PartnerPrimaryOrderID
             AND ( movementtext LIKE '%' + left(o.PUName,5) + '%' OR movementtext LIKE '%' + o.PartnerReference2 + '%' )
             AND movementcode IN ( 'SetTruckLoad' ))
             AND ISNULL (MovementItem , '') <> '') <=
         (SELECT COUNT(DISTINCT MovementItem)
         FROM tagnet_AppointmentSPN_OrderMovementEvents
            WHERE JobRecID IN (SELECT JobRecID
         FROM tagnet_AppointmentSPN_Orders
            WHERE PartnerPrimaryOrderID = o.PartnerPrimaryOrderID)
           AND ISNULL (MovementItem , '') <> '')
       GROUP BY 
       o.PartnerPrimaryOrderID, 
        --JobControlNumber, 
        PartnerReference2, 
        puname,
        dlname,
        onb.qonb

  '''
    sql2 = '''
              SELECT ordn.PartnerPrimaryOrderID,
	   par.partnername, 
       CASE 
			WHEN pickup.ServiceProviderID IS NULL THEN sp.serviceproviderid 
			ELSE pickup.ServiceProviderID  
			END as serviceproviderid, 
	   CAST(NoteDate AS date) [Note Date],
	   CASE
			when pickup.DriverUsername is null then dr.DriverUsername
			ELSE pickup.DriverUsername
			END as DriverUsername,

		CASE
			when pickup.Route is null then sp.Route
			ELSE pickup.Route
			END as Route

FROM tagnet_AppointmentSPN_OrderNotes ordn
                    
LEFT JOIN dbo.tagnet_appointmentSPN_partners par on par.PartnerID = ordn.PartnerID

LEFT JOIN (SELECT PartnerPrimaryOrderID, serviceproviderid, Route
			FROM [dbo].[tagnet_AppointmentDispatchSPN_OrderInfo]
			WHERE JobType = 'Delivery'
			GROUP BY PartnerPrimaryOrderID, serviceproviderid, Route) sp ON sp.PartnerPrimaryOrderID = ordn.PartnerPrimaryOrderID

OUTER APPLY (SELECT top 1 * FROM [dbo].[tagnet_AppointmentDispatchSPN_OrderInfo] WHERE JobType = 'PICKUP' AND PartnerPrimaryOrderID = ordn.PartnerPrimaryOrderID) pickup

outer apply (select top 1 DriverUsername from [dbo].[tagnet_AppointmentDispatchSPN_OrderInfo] INF
				WHERE INF.PartnerPrimaryOrderID = ordn.PartnerPrimaryOrderID
				AND JobType = 'Delivery'
				AND INF.DriverUsername is not null) dr

WHERE NoteCode = 'NC'
AND CAST(NoteDate as date) = CAST(GETDATE()-1 AS date) -- minus 1
AND sp.ServiceProviderID NOT IN (
SELECT ServiceProviderID FROM tagnet_AppointmentSPN_ServiceProviders
WHERE ISNULL(MasterSPCode, '' ) <> '')

GROUP BY ordn.PartnerPrimaryOrderID,par.partnername, CAST(NoteDate AS date),sp.serviceproviderid, pickup.ServiceProviderID,pickup.DriverUsername,dr.DriverUsername, pickup.Route, sp.Route
  '''

    cnxn = pyodbc.connect('DRIVER={ODBC Driver 17 for SQL Server};SERVER='+server+';DATABASE='+database+';UID='+username+';PWD='+ password)
    cursor = cnxn.cursor()

    cursor.execute(sql)
    columns = [column[0] for column in cursor.description]
    rows = cursor.fetchall()
    
    results = []
    for row in rows:
        results.append(dict(zip(columns, row)))

    #cursor = cnxn.cursor()
    cursor.execute(sql2)
    columns2 = [column[0] for column in cursor.description]
    rows2 = cursor.fetchall()
    
    results2 = []
    for row2 in rows2:
        results2.append(dict(zip(columns2, row2)))

    workbook  = xlsxwriter.Workbook(excelfile)
    workbook.close()
    writer = pd.ExcelWriter(excelfile, engine='xlsxwriter', datetime_format='mm/dd/yyyy hh:mm:ss', date_format='mm/dd/yyyy')
    workbook = writer.book
    format1 = workbook.add_format({'num_format': '0.00', 'bold': False})
    format2 = workbook.add_format({'num_format': 'mm/dd/yyyy'})
    format3 = workbook.add_format({'num_format': '#,##0', 'bold': True, 'align': 'center', 'border':False})
    format4 = workbook.add_format({'num_format': '0', 'bold': False})
    format5 = workbook.add_format({'num_format': '$#,##0.00', 'bold': False})


    if not results:
        print("No Result")
    else:
        df = pd.DataFrame.from_dict(results)
        body = df.to_html(justify='center', index=False)
        df = df.sort_values(by=['Origin'])
        df.to_excel(writer, sheet_name="SpiltShip", index=False, header=False, startrow=1)
        worksheet = writer.sheets["SpiltShip"]
        for col_num, value in enumerate(df.columns.values):
            worksheet.write(0, col_num, value, format3)
            worksheet.set_column('A:G',20)

    if not results2:
        print("No Results2")
    else:
        df2 = pd.DataFrame.from_dict(results2)
        #df = df.set_index('PartnerPrimaryOrderID')
        body2 = df2.to_html(justify='center', index=False)
        df2.to_excel(writer, sheet_name="NoCallNoShow", index=False, header=False, startrow=1)
        worksheet2 = writer.sheets["NoCallNoShow"]
        for col_num, value in enumerate(df2.columns.values):
            worksheet2.write(0, col_num, value, format3)
            worksheet2.set_column('A:C',20)

    writer.save()
 
    #email
    smtp2 = 'smtp-relay.example.com'
    port2 = 25
    fromaddr = 'user_d01ec9@example.com'
    password2 = '********'
    #recipients = ['user_17a4fe@example.com']
    #recipients = ['user_5c110e@example.com']
    recipients = ['user_284041@example.com','user_4b0062@example.com'
                  ,'user_bdc19e@example.com','user_94166d@example.com'
                  ,'user_630344@example.com','user_a988d9@example.com'
                  ,'user_859376@example.com', 'user_1b84ec@example.com'
                  ,'user_17a4fe@example.com','user_16017a@example.com'
                  ,'user_5a388a@example.com','user_6f8f64@example.com'
                  ,'user_dc3ab7@example.com','user_cbe3e4@example.com'
                  ,'user_4b733a@example.com','user_8720a5@example.com']
 
    msg = MIMEMultipart()
    msg['From'] = fromaddr
    msg['To'] = ', '.join(recipients)
    msg['Subject'] = query_name + ', ' + time.strftime("%m/%d/%Y")

    html = ''
    if not results2 and not results:
        html += '''There are no No Call No Show Codes or Split Shipment Codes for Yesterday.<br><br>'''
    elif not results2:
        html += '''There are no No Call No Show Codes for Yesterday.<br><br>'''
    else:
        html += '''Below are the No Call No Show Notes from Yesterday,<br><br>''' + body2 + '<br><br>'

    if not results:
        html += '''There are no Split Shipment Codes for Yesterday.'''
    else:
        html += '''Below are the Split Shipment Notes from Yesterday,<br><br>''' + body

    msg.attach(MIMEText(html, 'html'))

    if results or results2:
        part = MIMEBase('application', 'octet-stream')
        part.set_payload(open(excelfile, 'rb').read())
        encoders.encode_base64(part)
        part.add_header('Content-Disposition', 'attachment; filename=data.xlsx')
        msg.attach(part)

    server = smtplib.SMTP(smtp2, port2)
    text = msg.as_string()
    server.sendmail(fromaddr, recipients, text)
    server.quit()


    server = smtplib.SMTP(smtp2, port2)
   # server.starttls()
   # server.login(fromaddr, password2)
    text = msg.as_string()
    server.sendmail(fromaddr, recipients, text)
    server.quit()


def main():
    grab_data_email()

main()
