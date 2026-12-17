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

# Distribution Control Flags
send_email = True   # Set to False to disable email sending
upload_ftp = True  # Set to True to enable SFTP upload

# Distribution Format Strategy:
# - Email: Sends Excel (.xlsx) file for business stakeholder compatibility
# - FTP: Uploads CSV (.csv) file for system integration and data processing

# SFTP Configuration
ftp_server = 'sftp.example.com'           # SFTP server hostname
ftp_username = 'masked_user'            # SFTP username
ftp_password = '********'               # SFTP password  
ftp_directory = '/home/user/outbound/reports'  # Target directory on SFTP server
ftp_port = 22                              # SFTP port

summaryname = ('Harbor Freight Deliveries Report '+ date.today().strftime('%Y%m%d'))
name = ('HarborFreightDailyDeliveries_' + date.today().strftime('%Y%m%d'))

server = 'masked-server.example.local' 
database = 'tagnet' 
username = 'masked_user' 
password = '********'
sql = 'EXEC dbo.sp_harbor_freight_daily_deliveries'

csvfile = 'E:\\Python code\\files\\'+name+'.csv'
csvfile_pipe = 'E:\\Python code\\files\\'+name+'_pipe.csv'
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
'user_899b19@example.com',
'user_1d76ce@example.com', 'user_17a4fe@example.com' 
]

#recipients = ['user_17a4fe@example.com']
#recipients = ['user_188856@example.com']
#recipients = ['user_66df3b@example.com']

subject = summaryname

def StoredProcedure2Csv():

    cnxn = pyodbc.connect('DRIVER={ODBC Driver 17 for SQL Server};SERVER='+server+';DATABASE='+database+';UID='+username+';PWD='+ password)
    cursor = cnxn.cursor()
    cursor.execute(sql) 

    columns = [column[0] for column in cursor.description]
    rows = cursor.fetchall()

    #.decode("utf-8")
    cursor.close()

    if not rows:
        sys.exit()
    
    # Generate standard CSV file (comma-delimited) for Excel processing
    my_file = open(csvfile, 'wb')
    wr = csv.writer(my_file)  # Default comma delimiter
    wr.writerow(columns)
    for row in rows:
        wr.writerow(row)
    my_file.close()
    
    # Generate pipe-delimited CSV file for FTP upload
    my_file_pipe = open(csvfile_pipe, 'wb')
    wr_pipe = csv.writer(my_file_pipe, delimiter='|')
    wr_pipe.writerow(columns)
    for row in rows:
        wr_pipe.writerow(row)
    my_file_pipe.close()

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
    """Send Excel file via email to recipients"""
    try:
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
        
        print("Email sent successfully")
        
    except Exception as e:
        print(f"Email failed: {str(e)}")
        # Continue execution - don't break the entire process

def upload_to_ftp():
    """Upload CSV file to SFTP server (Email continues to use Excel format)"""
    try:
        import paramiko
        
        # Create SFTP client
        ssh = paramiko.SSHClient()
        ssh.set_missing_host_key_policy(paramiko.AutoAddPolicy())
        
        # Connect to SFTP server
        ssh.connect(ftp_server, port=ftp_port, username=ftp_username, password=ftp_password)
        sftp = ssh.open_sftp()
        
        # Change to target directory
        sftp.chdir(ftp_directory)
        
        # Upload the pipe-delimited CSV file for FTP distribution
        remote_filename = f'{name}.csv'
        sftp.put(csvfile_pipe, remote_filename)
        
        # Close connections
        sftp.close()
        ssh.close()
        
        print(f"Successfully uploaded {remote_filename} to SFTP server")
        
    except Exception as e:
        print(f"SFTP upload failed: {str(e)}")
        # Continue execution - don't break the entire process

def main():
    # Always generate data and files
    StoredProcedure2Csv()
    ExcelTabs()
    
    # Conditional distribution based on flags
    if send_email:
        email_data()
    
    if upload_ftp:
        upload_to_ftp()
    
    print("Process completed")

main()
