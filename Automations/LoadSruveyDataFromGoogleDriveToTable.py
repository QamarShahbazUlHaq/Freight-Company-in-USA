import io
import traceback
import smtplib
from datetime import date
from email.mime.multipart import MIMEMultipart
from email.mime.text import MIMEText

import gspread
import pandas as pd
from google.auth.transport.requests import AuthorizedSession
from sqlalchemy import create_engine
from sqlalchemy.types import Integer, NVARCHAR


def send_email(body):
    smtp_server = 'smtp.gmail.com'
    smtp_port = 587
    smtp_username = 'masked_user'
    smtp_password = "********"
    today = date.today()
    date_str = today.strftime('%m.%d.%y')
    message = MIMEMultipart()
    message['From'] = 'user_408400@example.com'
    message['To'] = 'user_408400@example.com'
    message['Subject'] = rf"Python automations LoadSruveyDataFromGoogleDriveToTable Python Script failed at {date_str}"
    message.attach(MIMEText(body, 'html'))
    with smtplib.SMTP(smtp_server, smtp_port) as smtp:
        smtp.starttls()
        smtp.login(smtp_username, smtp_password)
        smtp.send_message(message)

    print("Email sent successfully with attachment")


# ==========================================
# Google Drive files -> SQL Server tables
# Every entry below is loaded into its own table and the whole table is replaced on each run.
#   drop_last_column : the survey sheet has one trailing helper column that is not loaded
#   dtype            : explicit SQL types (sized columns, NVARCHAR so names such as "CASTAÑO" load correctly)
# ==========================================
SOURCES = [
    {
        "name": "Surveys of all accounts",
        "spreadsheet_id": "1WG_gQVX5U7JzWcGUVM5SiDNBNuUqDSjoRtrWjNDvWyU",
        "sheet_name": "Sheet1",
        "table_name": "FCT_Surveys_Of_All_Accounts",
        "drop_last_column": True,
        "dtype": None,
    },
    {
        # Tableau name: "Tableau Sat Team Users.xlsx"   (columns: Username, Full Name, Team)
        "name": "Catamaran user to team",
        "spreadsheet_id": "1yTl0tunqX84BE1MDU_3AkBqTamnCoaZeWJeamM46-_s",
        "sheet_name": "Sheet1",
        "table_name": "tagnet_Catamaran_User2Team_GoogleSheet",
        "drop_last_column": False,
        "dtype": {
            "Username": NVARCHAR(255),
            "Full Name": NVARCHAR(255),
            "Team": NVARCHAR(255),
        },
    },
    {
        # Tableau name: "PartnerID to CC Team"   (columns: Account, Partner ID,
        # Customer Care - Assignee on Zendesk, Key Account Manager (KAM))
        "name": "Catamaran partner to care team",
        "spreadsheet_id": "1WatpG0hdtQuOM8s5zIOkFR5sX44NcQXGW5CafJpwwEQ",
        "sheet_name": "Sheet1",
        "table_name": "tagnet_Catamaran_Partner2Team_GoogleSheet",
        "drop_last_column": False,
        "dtype": {
            "Account": NVARCHAR(255),
            "Partner ID": Integer(),
            "Customer Care - Assignee on Zendesk": NVARCHAR(255),
            "Key Account Manager (KAM)": NVARCHAR(255),
        },
    },
]

SERVICE_ACCOUNT_FILE = "E:\\Python code\\Automations\\Config\\client_secret_For_Accessing_Google_Drive_Files.json"

SQL_SERVER = "masked-server.example.local"
DATABASE = "tagnet"
SQL_USER = "masked_user"
SQL_PASSWORD = "********"


def read_google_file(gc, spreadsheet_id, sheet_name):
    """Return the sheet as a DataFrame.

    Works for a native Google Sheet and for an Excel (.xlsx) file stored in Google Drive
    (Tableau reads the two Catamaran files as .xlsx uploads, which gspread cannot open).
    """
    try:
        worksheet = gc.open_by_key(spreadsheet_id).worksheet(sheet_name)
        return pd.DataFrame(worksheet.get_all_records())
    except Exception as gspread_error:
        print(f"  gspread could not open {spreadsheet_id} ({type(gspread_error).__name__}); "
              f"trying it as an Excel file in Drive")
        session = AuthorizedSession(gc.http_client.auth)
        response = session.get(
            f"https://www.googleapis.com/drive/v3/files/{spreadsheet_id}",
            params={"alt": "media", "supportsAllDrives": "true"},
        )
        response.raise_for_status()
        return pd.read_excel(io.BytesIO(response.content), sheet_name=sheet_name, engine="openpyxl")


def clean_dataframe(df):
    """Trim text, turn blanks into NULL and drop completely empty rows."""
    df.columns = [str(c).strip() for c in df.columns]
    for column in df.columns:
        if df[column].dtype == object:
            df[column] = df[column].astype(str).str.strip()
            df[column] = df[column].replace({"": None, "nan": None, "None": None})
    return df.dropna(how="all")


errors = []

try:
    # ==========================================
    # 1. Google authentication (service account)
    # ==========================================
    gc = gspread.service_account(filename=SERVICE_ACCOUNT_FILE)

    # ==========================================
    # 2. SQL Server connection
    # ==========================================
    connection_string = (
        f"mssql+pyodbc://{SQL_USER}:{SQL_PASSWORD}@{SQL_SERVER}/{DATABASE}"
        "?driver=ODBC+Driver+17+for+SQL+Server"
    )
    # fast_executemany for faster inserts
    engine = create_engine(connection_string, fast_executemany=True)
except Exception as error:
    errors.append(
        f"<h3>Setup failed</h3><p><strong>Error:</strong> {error}</p><pre>{traceback.format_exc()}</pre>"
    )
    gc = None
    engine = None

if gc is not None and engine is not None:
    for source in SOURCES:
        try:
            print(f"Loading {source['name']} ...")
            df = read_google_file(gc, source["spreadsheet_id"], source["sheet_name"])

            if source["drop_last_column"]:
                df = df.iloc[:, :-1]

            if source["dtype"]:
                df = clean_dataframe(df)
                missing = [c for c in source["dtype"] if c not in df.columns]
                if missing:
                    raise ValueError(f"Columns missing in Google file: {missing}. Found: {list(df.columns)}")
                df = df[list(source["dtype"].keys())]
                if "Partner ID" in df.columns:
                    df["Partner ID"] = pd.to_numeric(df["Partner ID"], errors="coerce").astype("Int64")
                    df = df.dropna(subset=["Partner ID"])

            # never wipe a good table because Google returned nothing
            if df.empty:
                raise ValueError("Google file returned no rows - table was NOT replaced.")

            # ==========================================
            # 3. Create or Replace the whole table in SQL Server
            # ==========================================
            df.to_sql(
                name=source["table_name"],
                con=engine,
                schema='dbo',
                if_exists='replace',
                index=False,
                dtype=source["dtype"],
            )
            print(f"Table [dbo].[{source['table_name']}] has been successfully created/replaced "
                  f"in SQL Server ({len(df)} rows).")
        except Exception as error:
            print(f"FAILED {source['name']}: {error}")
            errors.append(
                f"<h3>{source['name']} -> [dbo].[{source['table_name']}]</h3>"
                f"<p><strong>Error:</strong> {error}</p><pre>{traceback.format_exc()}</pre>"
            )

if errors:
    error_body = "<h2>LoadSruveyDataFromGoogleDriveToTable failed</h2>" + "".join(errors)
    try:
        send_email(error_body)
    except Exception as email_error:
        print(f"Email notification failed: {email_error}")

    raise SystemExit(1)
