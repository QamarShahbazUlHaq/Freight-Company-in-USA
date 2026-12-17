-- 06: Surya Furniture's "Past 7 Days" tab measures the window from the current time and shows
-- dates without time (Surya_furnitureInvoice.py), unlike Cornerstone. send_invoices.py needs its own layout name.
-- Safe to re-run. Changes one row in the config table only.
UPDATE caching.InvoiceEmailToCustomers_Partner
SET Layout = 'statement_two_tab_date', UpdatedAt = SYSDATETIME()
WHERE PartnerName = 'Surya Furniture';
