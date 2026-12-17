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

# Database connection info
tagserver = 'masked-server.example.local' 
tagdatabase = 'tagnet' 
tagusername = 'masked_user' 
tagpassword = '********'

sqlprocedure = "FourHandsHospitalityReport"
sql1 = 'SET NOCOUNT ON; EXEC [dbo].[sp_Get_FourHandsHospitalityReport]'

# Files
csvfile = 'E:\\Python code\\files\\'+sqlprocedure+'.csv'
excelfile = 'E:\\Python code\\files\\'+sqlprocedure+'.xlsx'

# Date Variables 
today = date.today()
yesterday = today - timedelta(days=1)
eightdaysago = yesterday - timedelta(days=6)

# Email Info
smtp = 'smtp-relay.example.com'
port = 25
fromaddr = 'user_b3a797@example.com'

recipients = ['user_74c437@example.com','user_c4faad@example.com','user_b3ec04@example.com','user_bf1ba8@example.com',
			  'user_5ce2c0@example.com','user_435ace@example.com','user_f374a7@example.com','user_435ace@example.com', 'user_17a4fe@example.com']

#recipients = ['user_408400@example.com','user_435ace@example.com','user_f374a7@example.com']

subject = "FourHands Hospitality Report " + today.strftime('%m/%d/%y')
body = "Hello,\n\n Attached is the FourHands Hospitality report.\n\n Thank you!"
attachmentname = subject+'.xlsx'


class TagnetData:
    def __init__(self, server, database, username, password, sql1):
        self.server = server
        self.database = database
        self.username = username
        self.password = password
        self.sql1 = sql1

    def StoredProcedure2Csv(self):
        # Connect to SQL Server
        cnxn = pyodbc.connect(
            'DRIVER={ODBC Driver 17 for SQL Server};'
            f'SERVER={self.server};DATABASE={self.database};UID={self.username};PWD={self.password}'
        )
        cursor = cnxn.cursor()

        print(self.sql1)
        print("Connection Done")

        # Execute stored procedure
        cursor.execute(self.sql1)
        print("SQL Done")

        # Loop through all result sets until we get one with a description
        # This handles scenarios where the sproc may return messages or empty sets first.
        while cursor.description is None:
            more = cursor.nextset()
            if not more:
                # No more sets and still no description found
                print("No valid result set returned by stored procedure.")
                sys.exit(1)

        # Now we have a valid result set with columns
        columns = [column[0] for column in cursor.description]
        rows = cursor.fetchall()

        if not rows:
            print("No rows returned from the stored procedure.")
            sys.exit(1)

        # Write to CSV file
        with open(csvfile, 'wb') as my_file:
            wr = csv.writer(my_file, dialect='excel')
            wr.writerow(columns)
            for row in rows:
                wr.writerow(row)

        cursor.close()
        cnxn.close()
        return csvfile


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
        with open(excelfile, 'rb') as f:
            part.set_payload(f.read())
        encoders.encode_base64(part)
        part.add_header('Content-Disposition', 'attachment; filename=' + self.attachmentname)

        msg.attach(part)
        msg.attach(MIMEText(self.body, 'plain'))

        server = smtplib.SMTP(self.smtp, self.port)
        text = msg.as_string()
        server.sendmail(self.fromaddr, self.recipients, text)
        server.quit()


class XlsxWriterCustom:
    def __init__(self, csvfile, excelfile):
        self.csvfile = csvfile
        self.excelfile = excelfile

    def Excel(self):
        workbook = xlsxwriter.Workbook(self.excelfile)
        workbook.close()

        writer = pd.ExcelWriter(self.excelfile, engine='xlsxwriter', 
                                datetime_format='mm/dd/yyyy hh:mm:ss', date_format='mm/dd/yyyy')
        workbook = writer.book

        format3 = workbook.add_format({'num_format': '#,##0', 'bold': True, 'align': 'center', 'border': False})

        df = pd.read_csv(self.csvfile, encoding='utf-8')
        df.to_excel(writer, sheet_name='Sheet1', index=False, header=False, startrow=1)

        worksheet = writer.sheets['Sheet1']
        for col_num, value in enumerate(df.columns.values):
            worksheet.write(0, col_num, value, format3)
        worksheet.set_column('A:S', 14)

        writer.save()


def Main():
    x = TagnetData(tagserver, tagdatabase, tagusername, tagpassword, sql1)
    x.StoredProcedure2Csv()

    y = XlsxWriterCustom(csvfile, excelfile)
    # If you want the Excel file, uncomment the line below
    y.Excel()

    z = Email(smtp, port, fromaddr, recipients, subject, body, attachmentname)
    # If you want to send email, uncomment the line below
    z.Email_data()

if __name__ == "__main__":
    Main()
