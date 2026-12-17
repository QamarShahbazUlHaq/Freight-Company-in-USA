-- Custom SQL extracted from Tableau workbook: AR Reports - Latest
-- Project: Simform   Workbook ID: 93f7a7ba-4fae-40eb-839a-daea62ebd4f2
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Unapplied Amount | Custom SQL query: Custom SQL Query =====
select  c.CustomerNumber as CustomerNo , c.CustomerName as CustomerName ,c.MasterAccountCustomerNumber as MasterCustomerNo ,
case when c.MasterAccountCustomerNumber is null then c.CustomerName 
when c.MasterAccountCustomerNumber is not null THEN (select MAX(customer_name) from cops_reporting.customers where master_customer_no is null and customer_no = c.MasterAccountCustomerNumber and c.CompanyNumber = company_no)  end as MasterCustomerName,
c.[Salespersoncode1],c.[Salespersoncode2] ,
partner.PartnerName,
    o.ServiceLevel , aub.*
FROM  tagnet.dbo.tagnet_COPS_OrderFile cOrder
INNER JOIN tagnet_COPS_CustomerFile c ON c.CustomerNumber = cOrder.CustomerNumber
and c.CompanyNumber = cOrder.CompanyNumber
LEFT JOIN tagnet.dbo.tagnet_AppointmentSPN_JobRecID2COPSControlNumber j2c ON j2c.COPSCompanyNumber = cOrder.CompanyNumber
    AND j2c.COPSControlNumber = cOrder.ControlNumber
LEFT JOIN tagnet.dbo.tagnet_AppointmentSPN_Orders o ON o.JobRecID = j2c.JobRecID
LEFT JOIN tagnet.dbo.tagnet_AppointmentSPN_Partners partner ON partner.PartnerID = o.PartnerID
FULL OUTER JOIN [cops_reporting].[apply_unapplied_batch_details] aub on aub.[company_no] = cOrder.HIBillingCompany and aub.numeric_invoice_no = cOrder.HIInvoiceNo
and aub.customer_no = cOrder.CustomerNumber

-- ===== [2] Data source: Unapplied Amount | Custom SQL query: Custom SQL Query =====
select  c.CustomerNumber as CustomerNo , c.CustomerName as CustomerName ,c.MasterAccountCustomerNumber as MasterCustomerNo ,
case when c.MasterAccountCustomerNumber is null then c.CustomerName 
when c.MasterAccountCustomerNumber is not null THEN (select MAX(customer_name) from cops_reporting.customers where master_customer_no is null and customer_no = c.MasterAccountCustomerNumber and c.CompanyNumber = company_no)  end as MasterCustomerName,
c.[Salespersoncode1],c.[Salespersoncode2] ,
partner.PartnerName,
    o.ServiceLevel , aub.*
FROM  tagnet.dbo.tagnet_COPS_OrderFile cOrder
INNER JOIN tagnet_COPS_CustomerFile c ON c.CustomerNumber = cOrder.CustomerNumber
and c.CompanyNumber = cOrder.CompanyNumber
LEFT JOIN tagnet.dbo.tagnet_AppointmentSPN_JobRecID2COPSControlNumber j2c ON j2c.COPSCompanyNumber = cOrder.CompanyNumber
    AND j2c.COPSControlNumber = cOrder.ControlNumber
LEFT JOIN tagnet.dbo.tagnet_AppointmentSPN_Orders o ON o.JobRecID = j2c.JobRecID
LEFT JOIN tagnet.dbo.tagnet_AppointmentSPN_Partners partner ON partner.PartnerID = o.PartnerID
FULL OUTER JOIN [cops_reporting].[apply_unapplied_batch_details] aub on aub.[company_no] = cOrder.HIBillingCompany and aub.numeric_invoice_no = cOrder.HIInvoiceNo
and aub.customer_no = cOrder.CustomerNumber

