#Imports
import codecs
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
yesterday = date.today() - timedelta(1)
summaryname = ('NC200 Registrations '+ yesterday.strftime('%m/%d/%y'))


server = 'masked-server.example.local' 
database = 'tagnet' 
username = 'masked_user' 
password = '********'
name = 'NC200Registrations'

sql = '''
SELECT poh.PartnerPrimaryOrderID, poh.DateAdded, ord.servicelevel, ord.ServiceProviderID, ord.DLName as Consignee, ord.DLAddress1 as [Address], geo.Route, ul.Zipcode as DeliverZip
FROM dbo.tagnet_appointmentSPN_partnerorderheaders poh
--join partner address points where the type is ul, select zipcode
left JOIN (SELECT PartnerPrimaryOrderID, zipcode
FROM dbo.tagnet_AppointmentSPN_PartnerAddressPoints
WHERE addresstype = 'ul') ul
ON ul.PartnerPrimaryOrderID = poh.PartnerPrimaryOrderID
JOIN dbo.tagnet_appointmentSPN_orders ord ON ord.PartnerPrimaryOrderID = poh.PartnerPrimaryOrderID
--then join route table to address point zipcode
left join dbo.tagnet_Geo_Zipcode2RouteSPN geo on geo.Zipcode = ul.Zipcode  
and geo.serviceProviderID = ord.ServiceProviderID
WHERE ord.ServiceProviderID = 'NC200'
AND ord.JobType = 'Delivery'
AND CAST(DateAdded as date) = CAST(GETDATE()-1 as date)
GROUP BY poh.PartnerPrimaryOrderID, poh.DateAdded, ord.jobtype, ord.servicelevel, ord.ServiceProviderID, ord.DLName, ord.DLAddress1, geo.Route, ul.Zipcode'''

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
format6 = workbook.add_format({'num_format': 'dd/mm/yy', 'bold': False})

esmtp = 'smtp-relay.example.com'
eport = 25
efromaddr = 'user_6d686e@example.com'

erecipients = ['user_17a4fe@example.com','user_dc3ab7@example.com','user_20d835@example.com','user_8a9c12@example.com']
#erecipients = ['user_17a4fe@example.com', 'user_17a4fe@example.com']

subject = summaryname

def StoredProcedure2List(sql, server, database, username, password):

  cnxn = pyodbc.connect('DRIVER={ODBC Driver 17 for SQL Server};SERVER='+server+';DATABASE='+database+';UID='+username+';PWD='+ password)
  cursor = cnxn.cursor()
  cursor.execute(sql)

  columns = [column[0] for column in cursor.description]
  rows = cursor.fetchall()

    #.decode("utf-8")
  cursor.close()
  results = []

  if not rows:
    sys.exit()
  else:
    for row in rows:
          results.append(dict(zip(columns, row)))
  global df

  df = pd.DataFrame.from_dict(results)
  df = df[['PartnerPrimaryOrderID','DateAdded','servicelevel','ServiceProviderID', 'Consignee', 'Address', 'Route', 'DeliverZip']]
  df = df.sort_values(by=['DateAdded'])

def email_data(esmtp, eport, efromaddr, erecipients, df):



  body = df.to_html(justify='center', index=False)

  html = '''Below are the registrations for NC200 yesterday <br><br>'''
  html += body
  #html += '''<br><br> *Limit 200 results'''

  msg = MIMEMultipart()
  msg['From'] = efromaddr
  msg['To'] = ', '.join(erecipients)
  msg['Subject'] = subject

  msg.attach(MIMEText(html.encode('utf-8'), 'html', 'utf-8'))

  server = smtplib.SMTP(esmtp, eport)
  text = msg.as_string()
  server.sendmail(efromaddr, erecipients, text)
  server.quit()

def main():
  StoredProcedure2List(sql, server, database, username, password)
  email_data(esmtp, eport, efromaddr, erecipients, df)

main()