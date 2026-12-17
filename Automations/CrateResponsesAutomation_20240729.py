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

# Tagnet
tagserver = 'masked-server.example.local' 
tagdatabase = 'tagnet' 
tagusername = 'masked_user' 
tagpassword = '********'

# SQL Variables
custid = '30021'
#fromdate = date.today() - timedelta(30)
#todate =  date.today()
sqlprocedure = "tagnet_Parker_SPNCustomerInvoiceDetails4"
sqlparams = custid #[custid, fromdate, todate]
sql = '''
SELECT CAST(notedate as date) [SC Code Date],
ord.PartnerPrimaryOrderID,
ord.ServiceProviderID,
ord.JobControlNumber,
--q.DynamicQaQuestionId,
q.Question,
a.AnswerText
FROM dbo.tagnet_appointmentSPN_ordernotes onotes
JOIN dbo.tagnet_AppointmentSPN_Orders ord ON
ord.PartnerPrimaryOrderID = onotes.PartnerPrimaryOrderID

LEFT JOIN dbo.tagnet_AppointmentSPN_DynamicQaAnswers a
ON ord.JobRecID = a.JobRecId

LEFT JOIN config.tagnet_AppointmentSPN_DynamicQaQuestions q
ON a.DynamicQaQuestionId = q.DynamicQaQuestionId

WHERE NoteCode = 'SC'
AND ord.PartnerID IN(
'208',
'209',
'210',
'211',
'212',
'213',
'272',
'273',
'274',
'355',
'356', '553', '725')
AND q.DynamicQaQuestionId is not null
AND CAST(notedate as date) = CAST(getdate()-1 as date)
AND q.Question IN(
'Was your merchandise received in good condition?',
'Was there any damage to your residence caused by the delivery team?',
'Are you missing any portion of your order?',
'Was there any damage to the external package of your delivery?',
'Was the delivery team prompt and courteous?',
'Can you please rate your overall delivery experience?',
'Any other comments pertaining to your delivery experience?')

GROUP BY CAST(notedate as date),
ord.PartnerPrimaryOrderID,
ord.JobControlNumber,
--q.DynamicQaQuestionId,
q.Question,
a.AnswerText,
ord.ServiceProviderID

ORDER BY 1,2,3,4



'''

# Files
csvfile = 'E:\\Python code\\files\\'+sqlprocedure+'.csv'
excelfile = 'E:\\Python code\\files\\'+sqlprocedure+'.xlsx'
#Date Variables 
today = date.today()
yesterday = today - timedelta(days=1)
#eightdaysago = yesterday - timedelta(days=6)

# Email Info
smtp = 'smtp-relay.example.com'
port = 25
fromaddr = 'user_6d686e@example.com'
recipients = ['user_17a4fe@example.com', 'user_762fca@example.com', 'user_08dea1@example.com', 'user_f374a7@example.com', 'user_a988d9@example.com', 'user_d1d357@example.com']
subject = "Crate and Barrel Survey Responses " + yesterday.strftime('%m/%d/%y')
tabname = "Details"
body = "Hello,\n\n Attached are the responses for C&B\n\n Thank you!"
attachmentname = subject+'.xlsx'

class TagnetData:
    def __init__(self, server, database, username, password, sqlprocedure,params):
        self.server = server
        self.database = database
        self.username = username
        self.password = password
        self.sqlprocedure = sqlprocedure
        self.params = params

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
        workbook  = xlsxwriter.Workbook(excelfile)
        workbook.close()
        writer = pd.ExcelWriter(excelfile, engine='xlsxwriter', datetime_format='mm/dd/yyyy hh:mm:ss', date_format='mm/dd/yyyy')
        workbook = writer.book

        format1 = workbook.add_format({'num_format': '0.00', 'bold': False})
        format2 = workbook.add_format({'num_format': 'mm/dd/yyyy'})
        format3 = workbook.add_format({'num_format': '#,##0', 'bold': True, 'align': 'center', 'border':False})
        format4 = workbook.add_format({'num_format': '0', 'bold': False})
        format5 = workbook.add_format({'num_format': '$#,##0.00', 'bold': False})

        df = pd.read_csv(csvfile, encoding='utf-8')
        df.to_excel(writer, sheet_name=tabname, index=False, header=False, startrow=1)

        #Excel Formatting
        worksheet = writer.sheets[tabname]
        for col_num, value in enumerate(df.columns.values):
            worksheet.write(0, col_num, value, format3)
        worksheet.set_column('A:S', 14)
        worksheet.set_column('U:AA', 12.5, format5)
        #worksheet.set_column('V:X', 12.5)


        writer.save()

def Main():
    x = TagnetData(tagserver, tagdatabase, tagusername, tagpassword, sqlprocedure , sqlparams)
    x.StoredProcedure2Csv()

    y = XlsxWriter(csvfile, excelfile)
    y.Excel()

    z = Email(smtp, port, fromaddr , recipients , subject , body , attachmentname)
    z.Email_data()

Main()