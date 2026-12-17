-- Custom SQL extracted from Tableau workbook: Snoozed Orders
-- Project: Delivery   Workbook ID: 6010a60c-cd05-450c-87d9-f90555cbe7aa
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query =====
SELECT 
[PartnerPrimaryOrderID],
ord.[PartnerID],
ord.CreatedDate,
ord.orderstatus,
par.PartnerName,
[JobType],
[ServiceLevel],
[ServiceProviderID],



SnoozeUntil  FROM dbo.tagnet_appointmentSPN_ORders ord
INNER JOIN dbo.tagnet_appointmentSPN_partners par on par.PartnerID = ord.PartnerID 
where SnoozeUntil >>= CAST(GETDATE()+1 as date)
and ord.PartnerID NOT IN( 999, 3)

