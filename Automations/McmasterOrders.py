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


today = date.today()
yesterday = today - timedelta(days=1)
startdate = yesterday - timedelta(days=9)
enddate = yesterday - timedelta(days=3)


summaryname = ('McMaster Orders '+ today.strftime('%Y%m%d'))
name = ('McMaster Orders ' + today.strftime('%Y%m%d'))
server = 'masked-server.example.local' 
database = 'CopsReportingDb' 
username = 'masked_user' 
password = '********'
sql = '''
 

SELECT
    o.driver1 as IdpNumber
    ,o.control_no as ControlNumber
    
    --,o.pickup_req_arrive_datetime as OrderDate
    ,o.customer_type as CustomerType
    ,o.customer_no as CustomerNumber
   -- ,o.customer_reference as Reference
    ,isnull(isnull(o.actual_miles, o.rate_miles), 0) actual_miles
    
   -- ,o.bill_to_customer_name as CustomerName
   -- ,o.service_type as ServiceType
   -- ,isnull(st.service_description, st.service_long_name) as ServiceTypeName
    
  -- ,o.pickup_act_arrive_datetime as PickupActualArrive
    --,o.pickup_act_depart_datetime as PickupActualDepart
    --,o.deliver_act_arrive_datetime as DeliverActualArrive
    --,o.deliver_act_depart_datetime as DeliverActualDepart
    ,cast(o.deliver_act_arrive_datetime as date) as DeliverDate
   -- ,o.order_status_code as OrderStatus
   , CASE WHEN jc.IDPCost = 0 AND osbd.Charges01D1 < 0 THEN osbd.Charges01D1
            WHEN jc.IsNegotiated = 0 AND osbd.Charges01D1 > 0 AND o.customer_type = 'M' and jc.IDPDriverNumber NOT IN (8500, 5257) THEN (osbd.Charges01D1 + osbd.Charges02D1 + osbd.Charges03D1 + osbd.Charges04D1 + osbd.Charges05D1 + osbd.Charges06D1)
           ELSE jc.IDPCost
      END Cost
    ,(case when o.order_status_code NOT IN ('C','S') AND (o.no_bill_order IS NULL OR o.no_bill_order != 'Y') THEN dbo.tagnet_SumCOPSRevenue(o.no_bill_order, o.rate_bucket1, o.rate_bucket2, o.rate_bucket3, o.rate_bucket4, o.rate_bucket5, o.rate_bucket6, o.rate_bucket7, o.rate_bucket8, o.rate_bucket9, o.rate_bucket10, o.rate_bucket11) else 0 end) as Revenue
   -- ,(case when o.order_status_code NOT IN ('C','S') AND (o.no_bill_order IS NULL OR o.no_bill_order != 'Y') THEN dbo.tagnet_SumCOPSRevenue(o.no_bill_order, o.rate_bucket1, o.rate_bucket2, o.rate_bucket3, o.rate_bucket4, o.rate_bucket5, o.rate_bucket6, o.rate_bucket7, o.rate_bucket8, o.rate_bucket9, o.rate_bucket10, o.rate_bucket11) else 0 end) as Revenue
    --,jc.COPSQuoteRateRevenue as Revenue
    --,(case when o.order_status_code NOT IN ('C','S') AND (o.no_bill_order IS NULL OR o.no_bill_order != 'Y') THEN (o.rate_bucket1 + o.rate_bucket2 + o.rate_bucket3 + o.rate_bucket4 + o.rate_bucket5 + o.rate_bucket6 + o.rate_bucket7 + o.rate_bucket8 + o.rate_bucket9 + o.rate_bucket10 + o.rate_bucket11) else 0 end) as Revenue2
    --,jc.IDPCost as Cost
    
    
    
    
    
    --,jc.COPSQuoteRateRevenue as Revenue
    --,(case when o.order_status_code NOT IN ('C','S') AND (o.no_bill_order IS NULL OR o.no_bill_order != 'Y') THEN (o.rate_bucket1 + o.rate_bucket2 + o.rate_bucket3 + o.rate_bucket4 + o.rate_bucket5 + o.rate_bucket6 + o.rate_bucket7 + o.rate_bucket8 + o.rate_bucket9 + o.rate_bucket10 + o.rate_bucket11) else 0 end) as Revenue2
    --,jc.IDPCost as Cost
   
   -- ,isnull(jc.IsNegotiated, 0) as IsNegotiated
   -- ,isnull(jc.IsRated,0) as IsRated
   -- ,isnull(jc.IsDelivered,0) as IsDelivered
   -- ,brand.customer_type_description as BrandNameLong
   -- ,dbo.tagnet_CalcDriverPercent(jc.IDPCost,jc.COPSQuoteRateRevenue) as DriverPercent
    
FROM cops_reporting.orders o
    INNER JOIN cops_reporting.service_types st
        ON o.system_no = st.system_no AND o.company_no = st.company_no AND o.service_type = st.service_type
    INNER JOIN cops_reporting.customer_type_codes brand
        ON o.system_no = brand.system_no AND o.company_no = brand.company_no AND o.customer_type = brand.customer_type_code
    LEFT OUTER JOIN [tagnet].[dbo].[tagnet_JobCosting_ControlNumbers] jc ON o.company_no = jc.CompanyNumber 
                                                                                     AND o.control_no = jc.ControlNumber
    INNER JOIN [tagnet].[dbo].[tagnet_OrderAndSettlementBothDrivers] osbd ON jc.CompanyNumber = osbd.CompanyNumber 
                                                                                      AND jc.ControlNumber = osbd.ControlNumber


    join [tagnet].[dbo].[tagnet_COPS_OrderFile] ofi on ofi.ControlNumber = o.control_no and ofi.CompanyNumber = o.company_no
    /*LEFT JOIN [tagnet].dbo.tagnet_AppointmentSPN_JobRecID2COPSControlNumber jrc
ON o.control_no = jrc.COPSControlNumber AND o.company_no = jrc.COPSCompanyNumber

LEFT JOIN [tagnet].dbo.tagnet_AppointmentSPN_orders ord
ON jrc.JobRecID = ord.JobRecID*/


WHERE o.system_no = 1
    AND o.order_status_code <> 'C'
    AND brand.customer_type_description NOT IN('TAG', 'DEC EXPRESS')
    --AND o.pickup_req_arrive_datetime >= '2023-01-01'
    AND o.deliver_act_arrive_datetime  >= getdate()-2
   AND o.deliver_act_arrive_datetime  < getdate()-1
    --AND ofi.HIInvoiceDate >= '2023-01-01'
    --AND ofi.HIInvoiceDate <= getdate()-1
        --AND o.pickup_req_arrive_datetime >= '2023-08-31'
    --AND o.pickup_req_arrive_datetime <= '2023-09-07'
    --AND o.company_no = COALESCE(@companyNumber, o.company_no) 
    --and o.control_no = '3170639'
    --AND o.customer_type = 'M' 
    AND o.customer_no in ('82000', '75440', '76750', '90260')



  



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
#recipients = ['user_17a4fe@example.com']
recipients = ['user_cf8c31@example.com', 'user_dc3ab7@example.com', 'user_664a3e@example.com', 'user_3625c9@example.com','user_6dd0c8@example.com', 'user_17a4fe@example.com']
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