-- Custom SQL extracted from Tableau workbook: Free Astray
-- Project: Customer Service   Workbook ID: 999733a4-7ee0-4819-ab5d-71e4503b074c
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: Custom SQL Query (tagnet) | Custom SQL query: Custom SQL Query =====
SELECT /*TOP (1000)*/ poh.PartnerPrimaryOrderID,
par.PartnerName,
poh.DateAdded,
ord.BillingStatusCode
      ,[AccessorialCode]
      ,oa.[CreatedDate]
      ,[ApprovedBy],
 oa.AcessorialNote,
 note.LogText
  FROM [tagnet].[dbo].[tagnet_AppointmentSPN_OrderAccessorials] oa
  join dbo.tagnet_AppointmentSPN_Orders ord  on ord.jobrecid = oa.jobrecid
  join  dbo.tagnet_AppointmentSPN_PartnerOrderHeaders poh on ord.PartnerPrimaryOrderID = poh.PartnerPrimaryOrderID
  join dbo.tagnet_AppointmentSPN_Partners par on par.PartnerID = poh.PartnerID

  OUTER APPLY (SELECT TOP 1 LogText FROM  [tagnet].[dbo].[tagnet_AppointmentSPN_AuditLog] al
  where LogCode = 'Accessorial Note'
  AND logtext like '%free%'
  and ord.JobRecID = al.JobRecID) note

  where AccessorialCode = 'Free Astray'
  and poh.DateAdded >>=<[Parameters].[Parameter 1]>
  and poh.DateAdded << <[Parameters].[Parameter 2]> + 1
 -- order by 3 desc

