# --- Imports ---
import os
import datetime
from datetime import date, timedelta
import pyodbc
import pandas as pd
import numpy as np
import smtplib
from email.mime.multipart import MIMEMultipart
from email.mime.base import MIMEBase
from email.mime.text import MIMEText
from email import encoders
import tempfile

# --- Configurations ---
tagserver = 'masked-server.example.local'
tagdatabase = 'tagnet'
tagusername = 'masked_user'
tagpassword = '********'

Name = 'Additionaltime'
csvfile = f'E:\\Python code\\files\\{Name}.csv'
excelfile = f'E:\\Python code\\files\\{Name}.xlsx'

smtp = 'smtp-relay.example.com'
port = 25
fromaddr = 'user_b3a797@example.com'
recipients = ['user_5c110e@example.com']
Startdate = date.today()

if Startdate.weekday() == 0:
	Endate = Startdate - timedelta(days=3)
else:
	Endate = Startdate - timedelta(days=1)

subject = f"Additionaltime {Startdate:%m/%d/%y} to {Endate:%m/%d/%y}"
body = ""
attachmentname = subject + '.xlsx'

sql = f"EXEC t25_TimeOnSiteFullDataReport_Nico '{Endate}', '{Startdate}'"
print(f"SQL executed: {sql}")


# --- Classes ---
class TagnetData:
	def __init__(self, server, database, username, password, name):
		self.server = server
		self.database = database
		self.username = username
		self.password = password
		self.name = name

	def StoredProcedure2Csv(self):
		cnxn = pyodbc.connect(
			f'DRIVER={{ODBC Driver 17 for SQL Server}};SERVER={self.server};DATABASE={self.database};UID={self.username};PWD={self.password}')
		data = pd.read_sql(sql, cnxn)
		FCPS = data['MasterSP'].tolist()
		data.to_csv(csvfile, index=False)
		print('CSV created successfully')
		return data, FCPS


class XlsxWriter:
	def __init__(self, data, filter, excelfile):
		self.data = data
		self.excelfile = excelfile
		self.filter = filter

	def Excel(self):
		writer = pd.ExcelWriter(self.excelfile, engine='xlsxwriter', datetime_format='mm/dd/yyyy hh:mm:ss',
								date_format='mm/dd/yyyy')
		workbook = writer.book

		format3 = workbook.add_format({'num_format': '#,##0', 'bold': True, 'align': 'center'})
		format5 = workbook.add_format({'num_format': '$#,##0.00', 'bold': False})

		df = self.data
		for provider_id in self.filter:
			df_filtered = df[df['MasterSP'] == provider_id]
			df_filtered.to_excel(writer, sheet_name=provider_id, index=False, header=False, startrow=1)
			worksheet = writer.sheets[provider_id]

			# Write headers with formatting
			for col_num, value in enumerate(df.columns.values):
				worksheet.write(0, col_num, value, format3)

			worksheet.set_column('A:S', 18)
			worksheet.set_column('K:L', 18, format5)

		writer.close()


class Email:
    def __init__(self, smtp, port, fromaddr, subject, body, file_map):
        self.smtp = smtp
        self.port = port
        self.fromaddr = fromaddr
        self.subject = subject
        self.body = body
        self.file_map = file_map

    def Email_data(self):
        server = smtplib.SMTP(self.smtp, self.port)

        for sheet_name, file_path in self.file_map.items():
            recipient = f"{sheet_name}@agentgrid.net"  # Create recipient email dynamically
            msg = MIMEMultipart()
            msg['From'] = self.fromaddr
            msg['To'] = recipient
            msg['Subject'] = self.subject

            msg.attach(MIMEText(self.body, 'plain'))

            with open(file_path, 'rb') as f:
                part = MIMEBase('application', 'octet-stream')
                part.set_payload(f.read())
                encoders.encode_base64(part)
                part.add_header('Content-Disposition', f'attachment; filename="{os.path.basename(file_path)}"')
                msg.attach(part)

            server.sendmail(self.fromaddr, recipient, msg.as_string())
            print(f"Email sent to {recipient} with attachment {file_path}")

        server.quit()

# --- Helper Function ---
def split_excel_file_by_sheet(input_file):
    temp_dir = tempfile.TemporaryDirectory()
    file_map = {}

    excel = pd.ExcelFile(input_file)

    for sheet_name in excel.sheet_names:
        df = pd.read_excel(excel, sheet_name=sheet_name)
        temp_path = os.path.join(temp_dir.name, f"{sheet_name}.xlsx")
        df.to_excel(temp_path, index=False)
        file_map[sheet_name] = temp_path

    return temp_dir, file_map


# --- Main Execution ---
if __name__ == "__main__":
    x = TagnetData(tagserver, tagdatabase, tagusername, tagpassword, Name)
    data, FCPS = x.StoredProcedure2Csv()

    y = XlsxWriter(data, FCPS, excelfile)
    y.Excel()

    temp_dir_obj, file_map = split_excel_file_by_sheet(excelfile)

    z = Email(smtp, port, fromaddr, subject, body, file_map)
    z.Email_data()

    # Cleanup
    temp_dir_obj.cleanup()
