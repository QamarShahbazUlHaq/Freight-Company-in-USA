-- Custom SQL extracted from Tableau workbook: Accessorial revenue
-- Project: Finance   Workbook ID: e73ddd3e-c963-4d8c-8c79-126221cc799e
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Consulta SQL personalizada (tagnet) | Custom SQL query: Consulta SQL personalizada =====
select Partners.partnername, 
accessorials.AccessorialCode, 

(isnull(accessorials.AccessorialQty,0)*isnull(accessorials.AccessorialRevenueAmount,0)) as AccessorialRevenue,
(isnull(accessorials.AccessorialQty,0)*isnull(accessorials.AccessorialCostAmount,0)) as AccessorialCost,
accessorials.CreatedDate as AccessorialDate,
(isnull(orders.costBaseRate,0) + ISNULL(orders.costFSC,0) + isnull(orders.costBeyond,0) + isnull(orders.costaddons,0)) [TotalCost],
case 
        when orders.BillingStatusCode IS NULL then 'Unrated' -- (not complete service)
        when orders.BillingStatusCode = 'R' then 'Rated' -- (revenue and cost applied)
        when orders.BillingStatusCode = 'V' then 'Verification' -- (in billing verification)
        when orders.BillingStatusCode = '2' then 'To Be Invoiced' -- (in invoice queue)
        when orders.BillingStatusCode = 'I' then 'Invoiced' -- (COPS Control Number Created)
        else orders.BillingStatusCode  
    end as BillingStatusName,
orders.*

from tagnet_AppointmentSPN_OrderAccessorials accessorials

left join tagnet_AppointmentSPN_Orders orders on orders.JobRecID = accessorials.JobRecID
left join tagnet_AppointmentSPN_Partners Partners on Partners.PartnerID = orders.PartnerID

where 
(accessorials.CreatedDate >>= <[Parameters].[Parámetro 1]> and cast(accessorials.CreatedDate as date) <<= <[Parameters].[Parámetro 2]>)
 /* commented 2025-06-10 based on request 9147985832   OR
(accessorials.CreatedDate >>= DATEADD(year, -1, <[Parameters].[Parámetro 1]>) and cast(accessorials.CreatedDate as date) <<= DATEADD(year, -1, <[Parameters].[Parámetro 2]>))) */

-- ===== [2] Data source: Consulta SQL personalizada (tagnet) | Custom SQL query: Consulta SQL personalizada =====
select Partners.partnername, 
accessorials.AccessorialCode, 

(isnull(accessorials.AccessorialQty,0)*isnull(accessorials.AccessorialRevenueAmount,0)) as AccessorialRevenue,
(isnull(accessorials.AccessorialQty,0)*isnull(accessorials.AccessorialCostAmount,0)) as AccessorialCost,
accessorials.CreatedDate as AccessorialDate,
(isnull(orders.costBaseRate,0) + ISNULL(orders.costFSC,0) + isnull(orders.costBeyond,0) + isnull(orders.costaddons,0)) [TotalCost],
case 
        when orders.BillingStatusCode IS NULL then 'Unrated' -- (not complete service)
        when orders.BillingStatusCode = 'R' then 'Rated' -- (revenue and cost applied)
        when orders.BillingStatusCode = 'V' then 'Verification' -- (in billing verification)
        when orders.BillingStatusCode = '2' then 'To Be Invoiced' -- (in invoice queue)
        when orders.BillingStatusCode = 'I' then 'Invoiced' -- (COPS Control Number Created)
        else orders.BillingStatusCode  
    end as BillingStatusName,
orders.*

from tagnet_AppointmentSPN_OrderAccessorials accessorials

left join tagnet_AppointmentSPN_Orders orders on orders.JobRecID = accessorials.JobRecID
left join tagnet_AppointmentSPN_Partners Partners on Partners.PartnerID = orders.PartnerID

where 
(accessorials.CreatedDate >>= <[Parameters].[Parámetro 1]> and cast(accessorials.CreatedDate as date) <<= <[Parameters].[Parámetro 2]>)
 /* commented 2025-06-10 based on request 9147985832   OR
(accessorials.CreatedDate >>= DATEADD(year, -1, <[Parameters].[Parámetro 1]>) and cast(accessorials.CreatedDate as date) <<= DATEADD(year, -1, <[Parameters].[Parámetro 2]>))) */

