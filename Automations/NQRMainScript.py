
import smtplib
from email.mime.multipart import MIMEMultipart
from email.mime.base import MIMEBase
from email.mime.text import MIMEText
from email import encoders
import subprocess
import os
import traceback
import sys
import time

smtp2 = 'smtp-relay.example.com'
port2 = 25
fromaddr = 'user_6d686e@example.com'
recipients = ['user_408400@example.com']
summaryname = ('NQR Execution - ' )
subject = summaryname
def _send_error_email(body, subject_err=f"ERROR: {summaryname} - Transform Failed"):
    msg = MIMEMultipart()
    msg['From'] = fromaddr
    msg['To'] = 'user_408400@example.com'
    msg['Subject'] = subject_err
    msg.attach(MIMEText(body, 'plain'))
    try:
        smtp_server = smtplib.SMTP(smtp2, port2)
        smtp_server.sendmail(fromaddr, ['user_408400@example.com'], msg.as_string())
        smtp_server.quit()
    except Exception as send_exc:
        # If email sending fails, print to console but don't raise further
        print("Failed to send error email:", send_exc)

def runPythonScript(scriptName):
    current_dir = os.path.dirname(os.path.abspath(__file__))
    transform_script = os.path.join(current_dir, scriptName)
    try:
        print("Running ........."+scriptName)
        start_time = time.time()
        subprocess.run(["python", transform_script], check=True)
        end_time = time.time()
        print("Finished: Time taken: {:.2f} seconds".format(end_time - start_time))
    except subprocess.CalledProcessError as e:
        tb = traceback.format_exc()
        print("Transform script failed:", e)
        _send_error_email(
            scriptName+" failed with a CalledProcessError.\n\n"
            f"Command: {getattr(e, 'cmd', None)}\nReturn code: {getattr(e, 'returncode', None)}\n\nTraceback:\n{tb}",
            subject_err=f"ERROR: {summaryname} - Transform Failed"
        )
        sys.exit(1)
    except Exception as e:
        tb = traceback.format_exc()
        print("Unexpected error while running transform:", e)
        _send_error_email(
            "Unexpected error while running "+scriptName+".\n\n"
            f"Error: {e}\n\nTraceback:\n{tb}",
            subject_err=f"ERROR: {summaryname} - Transform Error"
        )
        sys.exit(1)

#runPythonScript("NQRTransformData.py")
#runPythonScript("NQRRawDataEmail.py")
runPythonScript("NQRRefreshTableauExtract.py")
#runPythonScript("NQRDashboardEmail.py")