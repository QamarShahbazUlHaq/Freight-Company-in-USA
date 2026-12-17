# send_invoices.py: weekly partner invoice emails

One script replaces the ~35 per-partner scripts. What each partner gets (recipients, subject, Excel layout, column formats, SMTP) comes from `caching.InvoiceEmailToCustomers_Partner`.

## One-time setup (Windows server)
1. Run `sql/06_surya_furniture_layout.sql` in DBeaver. It changes one config row.
2. Copy `send_invoices.py` and `invoice_email.ini.example` to the server, e.g. `E:\Python code\files\invoice_email\`.
3. Rename `invoice_email.ini.example` to `invoice_email.ini` and fill in the passwords.
4. Install packages: `pip install pyodbc pandas xlsxwriter`. Works with pandas 1.x and 2.x+.
5. Copy `Capturelogo.png` (Arhaus summary logo) to the path set in `arhaus_logo`.

## Test safely (no email to customers)
- `python send_invoices.py --partner "GCC" --dry-run`
  Builds the file only: no email, no database writes. The file goes to `output\<timestamp>_dryrun\`.
- `python send_invoices.py --partner "GCC" --test-to user_9a9292@example.com`
  Emails only you. RunLog shows TEST, and invoices are not marked as sent.

## Go live, one partner at a time
1. Set `IsActive = 1` for the partner.
2. Turn off that partner's old script in Task Scheduler.

## Schedule
Windows Task Scheduler, weekly, Wednesday:
`python "E:\Python code\files\invoice_email\send_invoices.py"`

It sends to every active partner whose `RunDays` includes today. Leave InvoiceMonthly.py as it is.

## What it does per partner
1. RunLog row (RUNNING)
2. Report proc
3. Attachment built exactly like the old script
4. Email
5. MarkSent, for DETAIL partners only
6. RunLog: SENT, NO_DATA, FAILED or TEST

## When it runs
- If a partner has no rows, no email is sent (NO_DATA). The exception is NuStep, which sends a "No info" sheet, as before.
- A failure in one partner is logged with the error and the others still run. The exit code is 1 if any partner failed.
- Every attachment is kept in `output\`, and the log is in `logs\send_invoices_YYYY-MM.log`.

## Checking a run
```sql
SELECT TOP 50 r.*, p.PartnerName FROM caching.InvoiceEmailToCustomers_RunLog r
JOIN caching.InvoiceEmailToCustomers_Partner p ON p.PartnerID = r.PartnerID ORDER BY r.RunID DESC;
```

## Layouts
| Layout | Partners | Old behaviour reproduced |
|---|---|---|
| standard | most | one tab, bold centred header, ColumnFormats widths/number formats |
| statement_two_tab | Cornerstone | "Past 7 Days" tab (midnight window) + full tab, Is_secondary rows green |
| statement_two_tab_date | Surya Furniture | "Past 7 Days" tab (window from current time, date only) + full tab |
| arhaus_summary | Arhaus | Summary tab with logo, addresses, total per invoice + detail tab |
| csv (AttachmentType=csv) | Outer | raw CSV attachment, same bytes as before |
