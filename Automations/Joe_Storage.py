# Imports
import datetime
from datetime import date, timedelta
import pyodbc
import pandas as pd
import xlsxwriter
import smtplib
from email.mime.multipart import MIMEMultipart
from email.mime.base import MIMEBase
from email.mime.text import MIMEText
from email import encoders

# Tagnet credentials
tagserver = 'masked-server.example.local'
tagdatabase = 'tagnet'
tagusername = 'masked_user'
tagpassword = '********'

# Date Variables
today = date.today()

if today.weekday() == 0:
	yesterday = today - timedelta(days=3)
else:
	yesterday = today - timedelta(days=1)

# SQL Queries
sql1 = f'''
SELECT o.PartnerPrimaryOrderID, AccessorialInternalNote, oa.CreatedDate
FROM tagnet_AppointmentSPN_OrderAccessorials oa
INNER JOIN tagnet_AppointmentSPN_Orders o ON oa.JobRecID = o.JobRecID
WHERE (AccessorialCode LIKE '%storage%' AND AccessorialInternalNote LIKE '%BILL:%')
AND oa.CreatedDate > '{yesterday.strftime('%Y-%m-%d')} 00:00:00'
ORDER BY oa.CreatedDate DESC
'''

sql2 = f'''
SELECT [ProId], [Process_message], [Process_date]
FROM [tagnet].[dbo].[RAQ_Accessorial_Storage_Log]
WHERE (Process_message LIKE 'UPDATE%' OR Process_message LIKE 'DELETE%' OR Process_message LIKE '%OVERRIDE%')
AND process_date > '{yesterday.strftime('%Y-%m-%d')} 00:00:00'
ORDER BY Process_date DESC
'''

# File Paths
File_name = "Storage_report"
excelfile = f'E:\\Python code\\files\\{File_name}.xlsx'

# Email Info
smtp = 'smtp-relay.example.com'
port = 25
fromaddr = 'user_6d686e@example.com'

recipients = ['user_9752a4@example.com','user_a988d9@example.com','user_bdc19e@example.com','user_b273b6@example.com',
			  'user_dc3ab7@example.com','user_859376@example.com','user_a09ab1@example.com','user_5c110e@example.com',
			  'user_dcfe47@example.com','user_66df3b@example.com','user_4b733a@example.com','user_3d5382@example.com']

subject = "Storage report"
body = ""
attachmentname = subject + '.xlsx'


class TagnetData:
    def __init__(self, server, database, username, password):
        self.server = server
        self.database = database
        self.username = username
        self.password = password

    def get_queries_as_dataframes(self):
        cnxn = pyodbc.connect(
            'DRIVER={ODBC Driver 17 for SQL Server};SERVER=' +
            self.server + ';DATABASE=' + self.database +
            ';UID=' + self.username + ';PWD=' + self.password
        )

        dfs = {
            'Accesorial Notes': pd.read_sql(sql1, cnxn),
            'Storage Log': pd.read_sql(sql2, cnxn)
        }

        cnxn.close()
        return dfs


class XlsxWriter:
    def __init__(self, excelfile):
        self.excelfile = excelfile

    def Excel(self, df_dict):
        writer = pd.ExcelWriter(self.excelfile, engine='xlsxwriter',
                                datetime_format='mm/dd/yyyy hh:mm:ss',
                                date_format='mm/dd/yyyy')
        workbook = writer.book
        header_format = workbook.add_format({
            'bold': True, 'align': 'center', 'border': False, 'bg_color': '#D7E4BC'
        })

        for sheet_name, df in df_dict.items():
            df.to_excel(writer, sheet_name=sheet_name,
                        index=False, header=False, startrow=1)
            worksheet = writer.sheets[sheet_name]
            for col_num, value in enumerate(df.columns.values):
                worksheet.write(0, col_num, value, header_format)
            worksheet.set_column(0, len(df.columns) - 1, 18)

        writer.save()


class Email:
    def __init__(self, smtp, port, fromaddr, recipients, subject, body, attachmentname):
        self.smtp = smtp
        self.port = port
        self.fromaddr = fromaddr
        self.recipients = recipients
        self.subject = subject
        self.body = body
        self.attachmentname = attachmentname

    def Email_data(self):
        msg = MIMEMultipart()
        msg['From'] = self.fromaddr
        msg['To'] = ', '.join(self.recipients)
        msg['Subject'] = self.subject

        part = MIMEBase('application', 'octet-stream')
        part.set_payload(open(excelfile, 'rb').read())
        encoders.encode_base64(part)
        part.add_header('Content-Disposition', f'attachment; filename={self.attachmentname}')
        msg.attach(part)
        msg.attach(MIMEText(self.body, 'plain'))

        server = smtplib.SMTP(self.smtp, self.port)
        server.sendmail(self.fromaddr, self.recipients, msg.as_string())
        server.quit()


def Main():
    data = TagnetData(tagserver, tagdatabase, tagusername, tagpassword)
    df_dict = data.get_queries_as_dataframes()

    writer = XlsxWriter(excelfile)
    writer.Excel(df_dict)

    email = Email(smtp, port, fromaddr, recipients, subject, body, attachmentname)
    email.Email_data()


Main()
