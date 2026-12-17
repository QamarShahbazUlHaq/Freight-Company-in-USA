import tableauserverclient as TSC
import pandas as pd
import io
import time
import re
import smtplib
from email.mime.multipart import MIMEMultipart
from email.mime.base import MIMEBase
from email.mime.text import MIMEText
from email import encoders
from datetime import datetime, timedelta

# Configuration
server_url = 'https://us-west-2b.online.tableau.com/'
site_id = 'fragilepaktableau'
token_name = 'NQR'
token_secret = '********'
workbook_id = '0b688d5c-7ce8-47be-a8a8-995d9166e897'

# Email Configuration
receiver_email = ['user_408400@example.com',
              'user_08dea1@example.com',
              'user_f374a7@example.com',
              'user_5c110e@example.com',
              'user_7bdb4a@example.com',
              'user_4504c1@example.com',
              'user_3d5382@example.com',
              'user_a09ab1@example.com']

#receiver_email = ['user_408400@example.com']
brand_name = 'Crate and Barrel'
sender_email = 'user_408400@example.com'
smtp_server = 'smtp.gmail.com'
smtp_port = 587
smtp_username = 'masked_user'
smtp_password = "********"

# Date Configuration - Previous Week (Monday to Sunday)
def get_previous_week_dates():
    today = datetime.now()
    last_monday = today - timedelta(days=today.weekday())
    prev_week_monday = last_monday - timedelta(weeks=1)
    prev_week_sunday = prev_week_monday + timedelta(days=6)
    return prev_week_monday, prev_week_sunday

prev_week_monday, prev_week_sunday = get_previous_week_dates()
date_range = f"{prev_week_monday.strftime('%d %B %Y')} to {prev_week_sunday.strftime('%d %B %Y')}"
print(f"Processing data for week: {date_range}")

def sanitize_filename(name):
    return re.sub(r'[<>:"/\\|?*]', '_', str(name))

def send_email_with_attachments(pdf_attachments):
    try:
        subject = f'Weekly Network Quality Report - {date_range}'
        body = f'''
Hello,

Please find attached the NQR reports for all Partners along with their Sub-Partners for {date_range}.

Kind Regards,

Masked User
FragilePak
'''

        message = MIMEMultipart()
        message['From'] = sender_email
        message['To'] = ', '.join(receiver_email)
        message['Subject'] = subject
        message.attach(MIMEText(body, 'plain'))

        for pdf_data, filename in pdf_attachments:
            part = MIMEBase('application', 'octet-stream')
            part.set_payload(pdf_data)
            encoders.encode_base64(part)
            part.add_header('Content-Disposition', f'attachment; filename="{filename}"')
            message.attach(part)

        with smtplib.SMTP(smtp_server, smtp_port) as smtp:
            smtp.starttls()
            smtp.login(smtp_username, smtp_password)
            smtp.send_message(message)
        
        print(f"Email sent successfully with {len(pdf_attachments)} attachments")
        return True
        
    except Exception as e:
        print(f"Failed to send email: {e}")
        return False

def get_partners_from_sheet(server, workbook_id):
    print("Looking for Partners sheet in workbook...")
    
    try:
        workbook = server.workbooks.get_by_id(workbook_id)
        server.workbooks.populate_views(workbook)
        
        partners_view = None
        for view in workbook.views:
            if 'partner' in view.name.lower():
                print(f"Found partners sheet: {view.name}")
                partners_view = view
                break
        
        if not partners_view:
            print("No partners sheet found")
            return None
        
        server.views.populate_csv(partners_view)
        
        if hasattr(partners_view.csv, '__iter__') and not isinstance(partners_view.csv, (bytes, str)):
            csv_string = ''.join(line.decode('utf-8') if isinstance(line, bytes) else line for line in partners_view.csv)
        else:
            csv_string = partners_view.csv

        df_partners = pd.read_csv(io.StringIO(csv_string))
        print(f"Partners sheet data - Columns: {df_partners.columns.tolist()}")
        print(f"Partners sheet data - Total rows: {len(df_partners)}")
        
        return df_partners
        
    except Exception as e:
        print(f"Error extracting partners sheet data: {e}")
        return None

def identify_partner_columns(df):
    partner_col = None
    subpartner_col = None
    
    print("Identifying columns...")
    
    for col in df.columns:
        col_lower = col.lower()
        if any(pattern in col_lower for pattern in ['child', 'sub']):
            subpartner_col = col
            print(f"Identified SUB-PARTNER column: '{col}'")
            break
    
    if not subpartner_col:
        for col in df.columns:
            col_lower = col.lower()
            if any(pattern in col_lower for pattern in ['location', 'store', 'branch']):
                subpartner_col = col
                print(f"Identified SUB-PARTNER column: '{col}'")
                break
    
    for col in df.columns:
        col_lower = col.lower()
        if col != subpartner_col and any(pattern in col_lower for pattern in ['customer', 'partner', 'brand', 'parent']):
            partner_col = col
            print(f"Identified PARTNER column: '{col}'")
            break
    
    if not partner_col and len(df.columns) >= 1:
        partner_col = df.columns[0]
        print(f"Using first column as partner: '{partner_col}'")
    
    if not subpartner_col and len(df.columns) >= 2:
        subpartner_col = df.columns[1] 
        print(f"Using second column as sub-partner: '{subpartner_col}'")
    
    print(f"PARTNER column: '{partner_col}'")
    print(f"SUB-PARTNER column: '{subpartner_col}'")
    
    if not df.empty:
        print(f"Sample verification - First row:")
        print(f"  {partner_col}: {df[partner_col].iloc[0]}")
        print(f"  {subpartner_col}: {df[subpartner_col].iloc[0]}")
    
    return partner_col, subpartner_col

# Main execution
tableau_auth = TSC.PersonalAccessTokenAuth(token_name, token_secret, site_id)
server = TSC.Server(server_url, use_server_version=True)

with server.auth.sign_in(tableau_auth):
    print("Signed in successfully.")

    df_partners = get_partners_from_sheet(server, workbook_id)
    
    if df_partners is None or df_partners.empty:
        print("Could not retrieve partner data from Partners sheet")
        exit()

    partner_col, subpartner_col = identify_partner_columns(df_partners)
    
    if not partner_col or not subpartner_col:
        print("Could not identify partner and sub-partner columns")
        exit()

    partner_mappings = {}
    
    for _, row in df_partners.iterrows():
        partner = row[partner_col]
        subpartner = row[subpartner_col]
        
        if pd.isna(partner) or pd.isna(subpartner):
            continue
            
        partner = str(partner).strip()
        subpartner = str(subpartner).strip()
        
        if partner not in partner_mappings:
            partner_mappings[partner] = []
        
        if subpartner not in partner_mappings[partner]:
            partner_mappings[partner].append(subpartner)

    print(f"PARTNER MAPPINGS FOUND:")
    for partner, subpartners in partner_mappings.items():
        print(f"  {partner}: {len(subpartners)} sub-partners")

    workbook = server.workbooks.get_by_id(workbook_id)
    server.workbooks.populate_views(workbook)
    
    main_view = None
    for view in workbook.views:
        if 'partner' not in view.name.lower():
            main_view = view
            break
    
    if not main_view:
        main_view = workbook.views[0]
    
    print(f"Using view for PDF generation: {main_view.name}")

    # Collect all PDFs in one list
    all_pdf_attachments = []
    total_partners = len(partner_mappings)
    total_subpartners = sum(len(subpartners) for subpartners in partner_mappings.values())
    
    for partner, subpartners in partner_mappings.items():
        print(f"\n{'='*50}")
        print(f"PROCESSING PARTNER: {partner}")
        print(f"{'='*50}")
        
        print(f"Generating Overview PDF for {partner}...")
        try:
            pdf_req = TSC.PDFRequestOptions(
                page_type=TSC.PDFRequestOptions.PageType.Unspecified,
                orientation=TSC.PDFRequestOptions.Orientation.Portrait,
            )
            pdf_req.vf(partner_col, partner)
            
            server.views.populate_pdf(main_view, pdf_req)
            
            overview_filename = f"{sanitize_filename(partner)}_OVERVIEW_{prev_week_monday.strftime('%Y%m%d')}_to_{prev_week_sunday.strftime('%Y%m%d')}.pdf"
            all_pdf_attachments.append((view.pdf, overview_filename))
            print(f"Generated overview PDF: {overview_filename}")
            
        except Exception as e:
            print(f"Failed to generate overview PDF for {partner}: {e}")

        if subpartners:
            print(f"Generating {len(subpartners)} individual PDFs...")
            successful_count = 0
            
            for i, subpartner in enumerate(subpartners, 1):
                print(f"[{i}/{len(subpartners)}] Generating PDF: {subpartner}")
                try:
                    pdf_req = TSC.PDFRequestOptions(
                        page_type=TSC.PDFRequestOptions.PageType.Unspecified,
                        orientation=TSC.PDFRequestOptions.Orientation.Portrait,
                    )
                    pdf_req.vf(partner_col, partner)
                    pdf_req.vf(subpartner_col, subpartner)

                    server.views.populate_pdf(main_view, pdf_req)
                    
                    safe_partner = sanitize_filename(partner)
                    safe_subpartner = sanitize_filename(subpartner)
                    pdf_filename = f"{safe_partner}_{safe_subpartner}_{prev_week_monday.strftime('%Y%m%d')}_to_{prev_week_sunday.strftime('%Y%m%d')}.pdf"
                    all_pdf_attachments.append((view.pdf, pdf_filename))
                    
                    successful_count += 1
                    print(f"Generated PDF: {pdf_filename}")
                    
                    time.sleep(2)
                    
                except Exception as e:
                    print(f"Failed to generate PDF for {subpartner}: {e}")
                    continue
            
            print(f"Successfully generated {successful_count}/{len(subpartners)} individual PDFs for {partner}")

    # Send single email with all PDF attachments
    if all_pdf_attachments:
        print(f"\n{'='*50}")
        print(f"SENDING SINGLE EMAIL WITH ALL REPORTS")
        print(f"{'='*50}")
        print(f"Total PDFs generated: {len(all_pdf_attachments)}")
        print(f"Total partners processed: {total_partners}")
        print(f"Total sub-partners processed: {total_subpartners}")
        
        email_sent = send_email_with_attachments(all_pdf_attachments)
        if email_sent:
            print(f"Successfully sent single email with all {len(all_pdf_attachments)} reports")
        else:
            print(f"Failed to send email with all reports")
    else:
        print(f"No PDFs generated, skipping email")

print("\n" + "="*50)
print("PROCESSING COMPLETED!")
print(f"All reports have been generated and emailed in a single email")
print(f"Date range: {date_range}")
print(f"Total PDFs sent: {len(all_pdf_attachments)}")
print(f"Sent to: {receiver_email}")