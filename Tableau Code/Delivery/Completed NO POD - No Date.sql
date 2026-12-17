-- Custom SQL extracted from Tableau workbook: Completed NO POD - No Date
-- Project: Delivery   Workbook ID: e39c74d0-333f-4d6d-b0bf-03700c3e03dd
-- Downloaded 8 Dec 2026. Read-only copy for reference; edits here do not change Tableau.

-- ===== [1] Data source: 192.168.0.82 | Custom SQL query: Custom SQL Query =====
SELECT 
ord.partnerid,
par.PartnerName,
ord.OrderStatus,
ord.DLActualArrive,
ord.BillingStatusCode,

ord.PartnerPrimaryOrderID,
--AD.AuditDate,
auditlog.LogDate,
auditlog.UserName



FROM dbo.tagnet_appointmentSPN_Orders ord 

JOIN dbo.tagNET_appointmentSPN_partners par on 
par.PartnerID = ord.PartnerID
/*
OUTER APPLY (SELECT MAX(AuditDate) AuditDate
			FROM [tagnet].[audit].[SPNOrders] ad
			WHERE ord.JobRecID = ad.JobRecId
			AND [NewOrderStateId] = 26
			) AD
*/
OUTER APPLY (SELECT TOP 1 substring(LogText, charindex('UserID:', LogText)+7, charindex(' Record', LogText)-7) UserName, ad.LogDate
  FROM [tagnet].[dbo].[tagnet_AppointmentSPN_AuditLog] ad 
  where logcode = 'save'
  and logtext like '%Completed (NO POD)%' 
  and ord.JobRecID = ad.jobrecid
  order by ad.LogDate desc
  ) auditlog

where orderstate = 26
and jobtype = 'Delivery'
and ord.PartnerID NOT IN (999)
and ord.DLActualArrive is null
and BillingStatusCode <<>> 'I'

