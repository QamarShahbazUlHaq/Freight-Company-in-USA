-- Custom SQL extracted from Tableau workbook: AR Reports
-- Project: Simform   Workbook ID: f4ce2487-bae6-48f1-8554-c6eb6883d345
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Cops_Reporting | Custom SQL query: Custom SQL Query =====
select  c.customer_no as CustomerNo , c.customer_name as CustomerName ,c.master_customer_no as MasterCustomerNo ,
case when c.master_customer_no is null then c.customer_name 
when c.master_customer_no is not null THEN (select MAX(customer_name) from cops_reporting.customers where master_customer_no is null and customer_no = c.master_customer_no and c.company_no = company_no)  end as MasterCustomerName,
adt.ar_document_type_name as DocumentName ,aub.* from [cops_reporting].[apply_unapplied_batch_details] aub
JOIN cops_reporting.customers c 
ON c.customer_no = aub.customer_no AND aub.system_no = c.system_no AND aub.company_no = c.company_no
JOIN [cops_reporting].[ar_document_types] adt
ON adt.[ar_document_type] = aub.document_type

-- ===== [2] Data source: order_types (cops_reporting.order_types) (CopsReportingDb) | Custom SQL query: Custom SQL Query =====
select aro1.[company_no] as CompanyNo , aro1.billing_customer_no, c.customer_name as CustomerName ,aro1.document_date as InvDate,aro1.apply_to_document_date as PaymentDate, aro1.numeric_invoice_no as InvoiceNo, aro1.aropen_status, sum(aro1.total_amount) as InvTotal,  
sum(aro2.total_amount) as PaymentTotal, max(aro2.document_date) as LastPayDate, count(aro2.apply_to_document_no) as TransactionCount,  
isnull((aro1.total_amount + sum(aro2.total_amount)), aro1.total_amount) as Balance,   
isnull(DateDiff(day, aro1.document_date, max(aro2.document_date)), DateDiff(day, aro1.document_date, GetDate())) as BalanceAge ,
adt.ar_document_type_name as DocumentName 
from [cops_reporting].ar_open_items aro1 LEFT OUTER JOIN [cops_reporting].ar_open_items aro2  
 ON aro1.document_type = 1 
  AND aro2.document_type <<>> 1  
  AND aro1.company_no = aro2.company_no  
  AND aro1.billing_customer_no = aro2.billing_customer_no  
  AND aro1.apply_to_document_date_key = aro2.apply_to_document_date_key  
  AND aro1.apply_to_document_no = aro2.apply_to_document_no  
  JOIN cops_reporting.customers c ON c.customer_no = aro1.billing_customer_no AND aro1.system_no = c.system_no AND aro1.company_no = c.company_no 
JOIN [cops_reporting].[ar_document_types] adt
ON adt.[ar_document_type] = aro1.document_type

WHERE aro1.numeric_invoice_no is not null and aro1.company_no = 1
GROUP BY aro1.[company_no],aro1.billing_customer_no,c.customer_name, aro1.document_date,aro1.apply_to_document_date , aro1.numeric_invoice_no, aro1.aropen_status, aro1.total_amount,adt.ar_document_type_name

-- ===== [3] Data source: CopsReportingDb | Custom SQL query: Custom SQL Query =====
SELECT s.company_no AS CompanyNumber, s.record_type AS RecordType, s.control_or_invoice_no AS ControlOrInvoiceNumber,   
                      s.sequence_no AS SequenceNumber, s.invoice_no AS InvoiceNumber, s.invoice_date AS InvoiceDate, s.billing_company_no AS BillingCompanyNumber,   
                      s.billing_customer_no AS BillingCustomerNumber, c.customer_name as CustomerName , s.revenue_date AS RevenueDate, s.customer_reference AS CustomerOrderReference,   
                      s.pay_by_no AS PayByNumber, s.service_type AS ServiceType, s.old_salesperson_no AS SalespersonNumber, s.customer_type AS CustomerType,   
                      s.operational_unit AS OperationalUnit, s.revenue_amount AS RevenueAmount, s.non_revenue_amount AS NonRevenueAmount,   
                      s.total_cash_applied AS TotalCashApplied, s.total_credit_memo_applied AS TotalCreditMemoApplied,   
                      s.total_debit_memo_applied AS TotaldebitMemoApplied, s.current_balance AS CurrentBalance, s.current_balance_date AS CurrentBalanceDate,   
                      s.posting_datetime AS PostingDateTime, s.disc_allowed_cash_reciepts AS DiscountAllowedCashReceipts  
FROM         cops_reporting.ar_summaries s JOIN cops_reporting.customers c ON c.customer_no = s.billing_customer_no
AND s.billing_company_no = c.company_no

